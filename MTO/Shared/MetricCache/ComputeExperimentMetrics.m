function [result, data, cached, stamps] = ComputeExperimentMetrics(data, names, options, refs)
% The public entry point or report has already validated the dataset.
scalar = (ischar(names) && isrow(names)) || (isstring(names) && isscalar(names));
if ischar(names) || isstring(names), names = cellstr(names); end
if isempty(names) || ~iscellstr(names)
    error('MToP:InvalidMetric', 'Specify a metric name or a list of names.');
end
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
[~,~,catalog] = ReadPlatformCatalog(fullfile(root,'Metrics'));
work = data;
if ~isempty(options.Reference)
    % The archive cache is keyed only by metric name. Work in a private
    % cache, including the bases used by averages and multitask scores.
    options.UseCache = false;
end
if ~options.UseCache && isfield(work,'Meta') && isstruct(work.Meta) && isfield(work.Meta,'PartialMetrics')
    work.Meta = rmfield(work.Meta,'PartialMetrics');
end
if (~options.UseCache || options.ForceRecompute) && isfield(work, 'Metrics')
    work = rmfield(work, 'Metrics');
    if isfield(work,'Meta') && isstruct(work.Meta) && isscalar(work.Meta) && ...
            isfield(work.Meta,'SchemaVersion') && isequal(work.Meta.SchemaVersion,2) && isfield(work.Meta,'MetricCache')
        work.Meta = rmfield(work.Meta,'MetricCache');
    end
end
if nargin < 4
    refs = [];
    if ~isempty(options.Reference), refs = ResolveMTOReference(data,options.Reference); end
end
% Reject the whole request before any score or Monte Carlo draw is made.
usesPoint = false;
dependencies = repmat({{}},size(names));
for k = 1:numel(names)
    if strcmpi(names{k},'Reps'), continue; end
    names{k} = ResolveMetricName(catalog,names{k},work);
    [spec, dependencies{k}] = MetricDefinition(names{k});
    usesPoint = usesPoint || strcmp(spec.Reference,'point');
    if ~isempty(spec.Reference)
        if isempty(refs), refs = ResolveMTOReference(data); end
        CheckMetricReference(names{k},refs,spec);
    end
end
if options.ForceRecompute
    stale = dependentCaches(data,names);
    work = takePartialMetrics(work,[names(:).',stale]);
end
if options.Verbose && usesPoint
    info = ReferenceSummary(refs,data);
    for i = 1:numel(info.Warnings), fprintf('%s\n',info.Warnings{i}); end
end
result = cell(size(names));
cached = false(size(names));
stamps = cell(size(names));
% On refresh evaluate requested bases before dependants. Keep caller order.
order = 1:numel(names);
if options.ForceRecompute || (isfield(data,'Meta') && isstruct(data.Meta) && isscalar(data.Meta) && ...
        isfield(data.Meta,'SchemaVersion') && isequal(data.Meta.SchemaVersion,2))
    % Each chain runs from the deepest base to the direct parent.
    % Schedule only requested metrics, preserving independent draw order.
    for k = 1:numel(names)
        [~,ids] = ismember(dependencies{k},names);
        dependencies{k} = [reshape(ids(ids>0),1,[]),k];
    end
    order = unique([dependencies{:}],'stable');
end
for i = order
    if strcmpi(names{i}, 'Reps')
        name = 'Reps';
        value = CreateMetricResult(data, 'Min', false, false);
        value.TableData = repmat(data.Reps, numel(data.Problems), numel(data.Algorithms));
    else
        name = names{i};
        [value, work, cached(i)] = ResolveExperimentMetric(work,name,options.Parallel,refs);
        if nargout > 3, stamps{i} = MetricProvenance(work,name); end
        if isempty(value.TableData)
            error('MToP:IncompatibleMetric', 'Metric %s has no values for this dataset.', name);
        end
    end
    value.Name = name;
    result{i} = value;
    if options.Verbose
        fprintf('MToP metric %s (cache hit = %d)\n', name, cached(i));
    end
end
if ~isequal(order,1:numel(names)) && isfield(work,'Metrics')
    [~,indices] = ismember(cellfun(@(r)r.Name,result,'UniformOutput',false),{work.Metrics.Name});
    % Keep prior cache entries in place, including unrelated or retired metrics.
    previous = 0;
    if options.UseCache && ~options.ForceRecompute && isfield(data,'Metrics')
        previous = numel(data.Metrics);
    end
    work.Metrics = work.Metrics([1:previous,unique(reshape(indices(indices>previous),1,[]),'stable')]);
end
if scalar, result = result{1}; end
if ~options.UseCache || ~isfield(work, 'Metrics'), return; end
if ~options.ForceRecompute || ~isfield(data, 'Metrics') || isempty(data.Metrics)
    data = work;
    return;
end
% Refreshing a base invalidates only its unrefreshed derived entries.
fresh = {work.Metrics.Name};
data = takePartialMetrics(data,[fresh,stale]);
drop = ismember({data.Metrics.Name},stale);
for j = find(drop)
    name = data.Metrics(j).Name;
    if ~isempty(MetricProvenance(data,name))
        data.Meta.MetricCache = rmfield(data.Meta.MetricCache,name);
    end
end
data.Metrics(drop) = [];
% Preserve the order and contents of unrelated cached metrics on refresh.
for j = 1:numel(work.Metrics)
    entry = work.Metrics(j);
    index = find(strcmp({data.Metrics.Name}, entry.Name), 1);
    if isempty(index), index = numel(data.Metrics) + 1; end
    data.Metrics(index).Name = entry.Name;
    data.Metrics(index).Result = entry.Result;
    stamp = MetricProvenance(work,entry.Name);
    if ~isempty(stamp), data.Meta.MetricCache.(entry.Name) = stamp; end
end
end

function stale = dependentCaches(data,requested)
% Invalidate full tables and partial observations by the same rule.
[~,names] = readPartialMetrics(data);
if isfield(data,'Metrics') && ~isempty(data.Metrics)
    names = [names,{data.Metrics.Name}];
end
remaining = setdiff(names,requested);
drop = false(size(remaining));
for j = 1:numel(remaining)
    [~,bases] = MetricDefinition(remaining{j});
    drop(j) = any(ismember(bases,requested));
end
stale = reshape(remaining(drop),1,[]);
end
