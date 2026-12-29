function output = ProcessDataMetrics(inputs, output, operation, argument, index)
% Retain compatible absolute caches and discard metrics that need a new comparison.
if nargin < 5, index = []; end
if isfield(output, 'Metrics'), output = rmfield(output, 'Metrics'); end
if isfield(output,'Meta') && isstruct(output.Meta) && isscalar(output.Meta) && ...
        isfield(output.Meta,'MetricCache') && isfield(output.Meta,'SchemaVersion') && isequal(output.Meta.SchemaVersion,2)
    output.Meta = rmfield(output.Meta,'MetricCache');
end
if ~all(cellfun(@(data) isfield(data, 'Metrics') && ~isempty(data.Metrics) && ...
        isstruct(data.Metrics) && all(isfield(data.Metrics, {'Name','Result'})), inputs))
    return;
end
names = {inputs{1}.Metrics.Name};
for i = 2:numel(inputs)
    names = intersect(names, {inputs{i}.Metrics.Name}, 'stable');
end
for i = 1:numel(names)
    entries = cell(size(inputs));
    for j = 1:numel(inputs)
        entries{j} = inputs{j}.Metrics(strcmp({inputs{j}.Metrics.Name}, names{i}));
    end
    try
        if ~all(cellfun(@isAbsolute, entries)), continue; end
        stamps = cellfun(@(d) MetricProvenance(d,names{i}),inputs,'UniformOutput',false);
        stamp = stamps{1};
        if ~all(cellfun(@(s) isequaln(s,stamp),stamps)), continue; end
        results = cellfun(@(entry) entry.Result, entries, 'UniformOutput', false);
        for j = 1:numel(inputs), checkLayout(results{j}, inputs{j}); end
        % Rounding raw objectives/violations can change feasibility and nonlinear metrics.
        % Repetition summaries (for example FR) also need fresh aggregation.
        summary = strcmp(names{i}, 'FR') || any(cellfun(@(result, data) ...
            size(result.TableData, 3) ~= data.Reps, results, inputs));
        recalculate = strcmp(operation, 'precision') || ...
            (any(strcmp(operation, {'split', 'merge'})) && argument == 3 && summary);
        if recalculate
            % A retired cache may have the same name as an unrelated function.
            if ~isvarname(names{i}), continue; end
            location = which(names{i});
            root = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'Metrics');
            if ~startsWith(location, [root filesep]), continue; end
            stamp = MetricProvenance(output,names{i},false);
            result = feval(names{i}, output);
            checkLayout(result, output);
        else
            switch operation
                case 'split'
                    result = splitMetric(results{1}, inputs{1}, argument, index);
                case 'merge'
                    results = cellfun(@(result) reduceMetric(result, index), results, 'UniformOutput', false);
                    result = mergeMetrics(results, argument, names{i});
                case 'reduce'
                    result = reduceMetric(results{1}, argument);
            end
            checkLayout(result, output);
        end
        entry = entries{1};
        entry.Result = result;
        if ~isAbsolute(entry), continue; end
        if ~isfield(output, 'Metrics'), output.Metrics = entry;
        else, output.Metrics(end+1) = entry; end
        if ~isempty(stamp), output.Meta.MetricCache.(names{i}) = stamp; end
    catch
        % An incompatible cache is optional; raw results remain available for recalculation.
    end
end
end

function valid = isAbsolute(entry)
% Old files may contain incorrect flags for these built-in relative metrics.
relative = {'Obj_NBR', 'Obj_UV', 'Obj_MTS', 'IGD_MTS', 'IGDp_MTS'};
valid = isscalar(entry) && ~ismember(entry.Name, relative);
if valid
    view = LegacyMetricResult(entry.Result, entry.Name);
    valid = isfield(view, 'IsRelative') && isequal(view.IsRelative, false);
end
end

function checkLayout(result, data)
rows = numel(result.RowName);
assert(rows == numel(data.Problems) || rows == sum([data.Problems.T]));
assert(~isempty(result.TableData) && size(result.TableData, 1) == rows && ...
    size(result.TableData, 2) == numel(data.Algorithms) && ...
    numel(result.ColumnName) == numel(data.Algorithms) && ...
    ismember(size(result.TableData, 3), [1, data.Reps]) && ndims(result.TableData) <= 3);
if isfield(result, 'ConvergeData')
    curve = result.ConvergeData;
    assert(isequal(size(curve.X), size(curve.Y)) && size(curve.X, 1) == rows && ...
        size(curve.X, 2) == numel(data.Algorithms) && size(curve.X, 3) == data.Reps && ...
        ndims(curve.X) <= 4 && ~isempty(curve.X));
end
if isfield(result, 'ParetoData')
    front = result.ParetoData;
    assert(numel(front.Optimum) == rows && size(front.Obj, 1) == rows && ...
        size(front.Obj, 2) == numel(data.Algorithms) && size(front.Obj, 3) == data.Reps);
end
end

function result = splitMetric(result, data, dimension, index)
indices = {':', ':', ':'};
indices{dimension} = index;
if dimension == 1
    % Metrics use either one row per problem or one row per task.
    if numel(result.RowName) ~= numel(data.Problems)
        edges = [0,cumsum([data.Problems.T])];
        rows = arrayfun(@(p)edges(p)+1:edges(p+1),index,'UniformOutput',false);
        indices{1} = [rows{:}];
    end
    result.RowName = result.RowName(indices{1});
elseif dimension == 2
    result.ColumnName = result.ColumnName(index);
end
result.TableData = result.TableData(indices{:});
if isfield(result, 'ConvergeData')
    result.ConvergeData.X = result.ConvergeData.X(indices{:}, :);
    result.ConvergeData.Y = result.ConvergeData.Y(indices{:}, :);
end
if isfield(result, 'ParetoData')
    result.ParetoData.Obj = result.ParetoData.Obj(indices{:});
    if dimension == 1
        result.ParetoData.Optimum = result.ParetoData.Optimum(indices{1});
    end
end
end

function result = reduceMetric(result, count)
% Preserve the recorded FE coordinates and the final table/front values.
if isfield(result, 'ConvergeData')
    result.ConvergeData.X = SampleDataHistory(result.ConvergeData.X, 4, count);
    result.ConvergeData.Y = SampleDataHistory(result.ConvergeData.Y, 4, count);
end
end

function result = mergeMetrics(results, dimension, name)
result = results{1};
% Compare compatibility views while retaining the first cache's field layout.
fields = sort(fieldnames(LegacyMetricResult(result, name)));
for i = 2:numel(results)
    next = results{i};
    assert(isequal(fields, sort(fieldnames(LegacyMetricResult(next, name)))) && strcmp(result.Metric, next.Metric));
    if dimension ~= 1, assert(isequal(result.RowName(:), next.RowName(:))); end
    if dimension ~= 2, assert(isequal(result.ColumnName(:), next.ColumnName(:))); end
    if dimension ~= 1 && isfield(result, 'ParetoData')
        assert(isequaln(result.ParetoData.Optimum(:), next.ParetoData.Optimum(:)));
    end
end
result.TableData = combine(results, dimension, @(r) r.TableData);
if dimension == 1
    result.RowName = combine(results, 2, @(r) r.RowName(:).');
elseif dimension == 2
    result.ColumnName = combine(results, 2, @(r) r.ColumnName(:).');
end
if isfield(result, 'ConvergeData')
    result.ConvergeData.X = combine(results, dimension, @(r) r.ConvergeData.X);
    result.ConvergeData.Y = combine(results, dimension, @(r) r.ConvergeData.Y);
end
if isfield(result, 'ParetoData')
    result.ParetoData.Obj = combine(results, dimension, @(r) r.ParetoData.Obj);
    if dimension == 1
        result.ParetoData.Optimum = combine(results, 2, @(r) r.ParetoData.Optimum(:).');
    end
end
end

function value = combine(results, dimension, extract)
parts = cellfun(extract, results, 'UniformOutput', false);
value = cat(dimension, parts{:});
end
