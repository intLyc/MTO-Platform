function output = ProcessDataMetrics(inputs, output, operation, argument, index)
% Slice absolute measurements by their stored axes. A missing problem
% implementation or reference must not erase historical observations.
% Reference eligibility is checked separately for scoring and cache reuse.
if nargin < 5, index = []; end
if isfield(output, 'Metrics'), output = rmfield(output, 'Metrics'); end
if isfield(output,'Meta') && isstruct(output.Meta) && isscalar(output.Meta) && ...
        isfield(output.Meta,'MetricCache') && isfield(output.Meta,'SchemaVersion') && isequal(output.Meta.SchemaVersion,2)
    output.Meta = rmfield(output.Meta,'MetricCache');
end
if isfield(output,'Meta') && isstruct(output.Meta) && isscalar(output.Meta) && isfield(output.Meta,'PartialMetrics')
    output.Meta = rmfield(output.Meta,'PartialMetrics');
end
available = cellfun(@metricNames,inputs,'UniformOutput',false);
names = available{1};
for i = 2:numel(inputs)
    names = intersect(names, available{i}, 'stable');
end
% Precision can invalidate only part of a complete table. Process it with
% the same measurement blocks as a partially scored archive.
if strcmp(operation,'precision'), names = {}; end
partialPlots = false(size(names));
refreshed = false(size(names));
for i = 1:numel(names)
    if LegacyHV.preserve(output,names{i})
        continue;
    end
    entries = cell(size(inputs));
    for j = 1:numel(inputs)
        entries{j} = inputs{j}.Metrics(strcmp({inputs{j}.Metrics.Name}, names{i}));
    end
    try
        if ~all(cellfun(@isRecordedMeasurement, entries)), continue; end
        results = cellfun(@(entry) entry.Result, entries, 'UniformOutput', false);
        for j = 1:numel(inputs), checkLayout(results{j}, inputs{j}); end
        % Repetition summaries (for example FR) need fresh aggregation.
        spec = MetricDefinition(names{i});
        summary = strcmp(spec.Aggregate,'repetitions') || any(cellfun(@(result, data) ...
            size(result.TableData, 3) ~= data.Reps, results, inputs));
        recalculate = any(strcmp(operation, {'split', 'merge'})) && argument == 3 && summary;
        if recalculate
            if ~canRefresh(names{i}), continue; end
            stamp = MetricProvenance(output,names{i},false);
            result = feval(names{i}, output);
            checkLayout(result, output);
        else
            stamp = transformedStamp(inputs,output,names{i},operation,argument);
            switch operation
                case 'split'
                    result = splitMetric(results{1}, inputs{1}, argument, index);
                    result = resizeMetricHistory(result,output,Inf);
                case 'merge'
                    results = cellfun(@(r,d) resizeMetricHistory(r,d,index),results,inputs,'UniformOutput',false);
                    [result, partialPlots(i)] = mergeMetrics(results, argument, names{i});
                case 'reduce'
                    result = resizeMetricHistory(results{1},inputs{1},argument);
            end
            checkLayout(result, output);
        end
        entry = entries{1};
        entry.Result = result;
        if ~isRecordedMeasurement(entry), continue; end
        output = storeMetric(output,entry,stamp);
        refreshed(i) = recalculate;
    catch
        % An incompatible cache cannot represent the entire output.
    end
end
output = carryPartialMetrics(inputs,available,output,operation,argument,index, ...
    names(partialPlots),names(refreshed));
end

function valid = canRefresh(name)
% A retired cache may have the same name as an unrelated function.
dataFolder = fileparts(fileparts(mfilename('fullpath')));
root = fullfile(fileparts(fileparts(dataFolder)), 'Metrics');
valid = isvarname(name) && startsWith(which(name),[root filesep]);
end

function names = metricNames(data)
names = {};
if isfield(data,'Metrics') && isstruct(data.Metrics) && all(isfield(data.Metrics,{'Name','Result'}))
    names = {data.Metrics.Name};
end
end

function stamp = transformedStamp(inputs,output,name,operation,axis)
% Distinct histories may still have compatible scores. Keep a common stamp
% only when it describes every part. Never assign today's implementation
% or RNG to a calculation performed elsewhere.
stamps = cellfun(@(d) MetricProvenance(d,name),inputs,'UniformOutput',false);
stamp = stamps{1};
if isempty(stamp), return; end
if axis == 1 && ismember(operation,{'split','merge'}) && ...
        isstruct(stamp) && isfield(stamp,'Reference') && startsWith(stamp.Reference,'SHA256 ')
    % Problem selection can change row numbers and the digest. Only re-key
    % after each original digest has been checked against its own task order.
    for j = 1:numel(inputs)
        s = stamps{j};
        if ~isstruct(s) || ~isfield(s,'Reference') || ~startsWith(s.Reference,'SHA256 ')
            stamp = [];
            return;
        end
        if ~strcmp(s.Reference,ReferenceIdentity(ResolveMTOReference(inputs{j}),name))
            % Retain the old digest so a stale score cannot become a hit.
            stamp = s;
            return;
        end
        stamps{j}.Reference = '';
    end
    stamp = stamps{1};
    if ~all(cellfun(@(s) isequaln(s,stamp),stamps)), stamp = []; return; end
    stamp.Reference = ReferenceIdentity(ResolveMTOReference(output),name);
elseif ~all(cellfun(@(s) isequaln(s,stamp),stamps))
    stamp = [];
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
    indices{1} = metricProblemRows(data.Problems,numel(result.RowName),index);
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

function [result, mixedPlots] = mergeMetrics(results, dimension, name)
result = results{1};
% Optional plots may differ across releases. Keep the shared table even
% when one release did not record curves or final fronts.
hasCurve = cellfun(@(r) isfield(r,'ConvergeData'),results);
hasFront = cellfun(@(r) isfield(r,'ParetoData'),results);
curves = all(hasCurve);
fronts = all(hasFront);
mixedPlots = (any(hasCurve) && ~curves) || (any(hasFront) && ~fronts);
for i = 2:numel(results)
    next = results{i};
    assert(strcmp(result.Metric,next.Metric));
    % The merge planner has already selected and reordered matching axes.
    % Display labels can differ between releases.
    if dimension ~= 1 && fronts
        a = result.ParetoData.Optimum(:);
        b = next.ParetoData.Optimum(:);
        if strcmp(ReferenceRequirement(name),'point')
            a = cellfun(@(x) max(x,[],1),a,'UniformOutput',false);
            b = cellfun(@(x) max(x,[],1),b,'UniformOutput',false);
        end
        assert(isequaln(a,b));
    end
end
result.TableData = combine(results, dimension, @(r) r.TableData);
if dimension == 1
    result.RowName = combine(results, 2, @(r) r.RowName(:).');
elseif dimension == 2
    result.ColumnName = combine(results, 2, @(r) r.ColumnName(:).');
end
if curves
    % For variable-length histories use the same final-value extension
    % as StoreMetricHistory. The original FE coordinates stay unchanged.
    width = max(cellfun(@(r) size(r.ConvergeData.X,4),results));
    for i = 1:numel(results)
        n = size(results{i}.ConvergeData.X,4);
        if n >= width, continue; end
        ids = [1:n,repmat(n,1,width-n)];
        results{i}.ConvergeData.X = results{i}.ConvergeData.X(:,:,:,ids);
        results{i}.ConvergeData.Y = results{i}.ConvergeData.Y(:,:,:,ids);
    end
    result.ConvergeData.X = combine(results, dimension, @(r) r.ConvergeData.X);
    result.ConvergeData.Y = combine(results, dimension, @(r) r.ConvergeData.Y);
elseif isfield(result,'ConvergeData')
    result = rmfield(result,'ConvergeData');
end
if fronts
    result.ParetoData.Obj = combine(results, dimension, @(r) r.ParetoData.Obj);
    if dimension == 1
        result.ParetoData.Optimum = combine(results, 2, @(r) r.ParetoData.Optimum(:).');
    end
elseif isfield(result,'ParetoData')
    result = rmfield(result,'ParetoData');
end
end

function value = combine(results, dimension, extract)
parts = cellfun(extract, results, 'UniformOutput', false);
value = cat(dimension, parts{:});
end

function output = storeMetric(output,entry,stamp)
if ~isfield(output,'Metrics')
    output.Metrics = entry;
else
    output.Metrics(end+1).Name = entry.Name;
    output.Metrics(end).Result = entry.Result;
end
if ~isempty(stamp) && isfield(output,'Meta') && isstruct(output.Meta) && isscalar(output.Meta)
    output.Meta.MetricCache.(entry.Name) = stamp;
end
end

function output = carryPartialMetrics(inputs,available,output,operation,axis,index,partialPlots,refreshed)
% A complete table can still lack plots for some runs. Keep disjoint
% source blocks for these metrics just as for a partially measured table.
complete = metricNames(output);
whole = {1:numel(output.Problems),1:numel(output.Algorithms),1:output.Reps};
[pending,partial] = cellfun(@readPartialMetrics,inputs,'UniformOutput',false);
partition = ismember(operation,{'merge','precision'});
if partition
    shared = setdiff(complete,[partialPlots,partial{:}]);
end
offset = 0;
for j = 1:numel(inputs)
    data = inputs{j};
    if partition
        % An earlier mixed merge already carries its full partition.
        % Never append an overlapping copy of its shared table.
        missing = setdiff(available{j},[shared,partial{j},refreshed],'stable');
        extra = cell(1,numel(missing));
        for m = 1:numel(missing)
            name = missing{m};
            entry = data.Metrics(strcmp(available{j},name));
            if ~isRecordedMeasurement(entry), continue; end
            block.Entry = entry;
            block.Index = {1:numel(data.Problems),1:numel(data.Algorithms),1:data.Reps};
            block.Stamp = MetricProvenance(data,name);
            extra{m} = block;
        end
        blocks = [pending{j},extra(~cellfun(@isempty,extra))];
    else
        blocks = pending{j};
    end
    if strcmp(operation,'precision')
        pieces = cellfun(@(b) precisionBlocks(b,data,output,index),blocks,'UniformOutput',false);
        pending{j} = [pieces{:}];
        continue;
    end
    for k = 1:numel(blocks)
        b = blocks{k};
        blocks{k} = [];
        if ismember(b.Entry.Name,refreshed), continue; end
        try
            result = b.Entry.Result;
            switch operation
                case 'merge'
                    result = resizeMetricHistory(result,data,index,b.Index);
                    b.Index{axis} = b.Index{axis}+offset;
                case 'split'
                    [found,local] = ismember(index,b.Index{axis});
                    if ~any(found), continue; end
                    selected.Problems = data.Problems(b.Index{1});
                    if axis == 1
                        b.Stamp = sliceStamp(data,b,local(found));
                    end
                    b.Index{axis} = reshape(find(found),1,[]);
                    if axis == 3 && summarizesRuns(b.Entry.Name)
                        result = blockSummary(output,b.Index,b.Entry.Name);
                        b.Stamp = [];
                    else
                        result = splitMetric(result,selected,axis,local(found));
                        result = resizeMetricHistory(result,output,Inf,b.Index);
                    end
                case 'reduce'
                    result = resizeMetricHistory(result,data,axis,b.Index);
            end
            b.Entry.Result = result;
            blocks{k} = b;
        catch
            % A malformed optional block must not prevent raw data processing.
        end
    end
    pending{j} = blocks(~cellfun(@isempty,blocks));
    if strcmp(operation,'merge'), offset = offset+size(data.Results,axis); end
end
pending = [pending{:}];
if isempty(pending), return; end
if isfield(output,'Meta') && ~(isstruct(output.Meta) && isscalar(output.Meta))
    output.Meta = struct('Original',{output.Meta});
end
if ~strcmp(operation,'reduce')
    pending = joinBlocks(pending,output,false);
end
% Joining across plot formats is safe for display but cannot replace the
% source blocks. A split can expose a new shared table, curve or front.
views = pending;
if ismember(operation,{'split','precision'}) && numel(pending) > 1
    views = joinBlocks(pending,output,true);
end
for k = 1:numel(views)
    b = views{k};
    if ~isequal(b.Index,whole), continue; end
    try
        checkLayout(b.Entry.Result,output);
        active = find(strcmp(b.Entry.Name,metricNames(output)),1);
        if isempty(active)
            output = storeMetric(output,b.Entry,b.Stamp);
        else
            % A split may restore one or both plots. Do not replace an
            % active table or attach old plots to a different measurement.
            result = output.Metrics(active).Result;
            if ~strcmp(result.Metric,b.Entry.Result.Metric) || ...
                    ~isequaln(result.TableData,b.Entry.Result.TableData), continue; end
            for field = {'ConvergeData','ParetoData'}
                key = field{1};
                if ~isfield(result,key) && isfield(b.Entry.Result,key)
                    output.Metrics(active).Result.(key) = b.Entry.Result.(key);
                end
            end
            % The shared stamp may be absent or describe a stale sibling.
            % Restore only the selected source's own provenance. A joint
            % display view keeps the stamp derived for the whole table.
            if ~isempty(b.Stamp) && any(cellfun(@(p) strcmp(p.Entry.Name,b.Entry.Name) && ...
                    isequal(p.Index,whole),pending))
                output.Meta.MetricCache.(b.Entry.Name) = b.Stamp;
            end
        end
    catch
        % Retain the original block if it cannot describe the full table.
    end
end
active = metricNames(output);
promoted = cellfun(@(b) isequal(b.Index,whole) && ismember(b.Entry.Name,active),pending);
pending = pending(~promoted);
if ~isempty(pending), output.Meta.PartialMetrics = pending; end
end

function blocks = precisionBlocks(block,source,rounded,changed)
% Keep measured values on unchanged records, including retired metrics.
% Split only along axes where the mask changes. Each child is rectangular.
ids = block.Index;
name = block.Entry.Name;
mask = changed(ids{:});
spec = MetricDefinition(name);
if ~any(mask(:)) || strcmp(spec.Input,'RunTimes')
    blocks = {block};
    return;
end
if strcmp(spec.Aggregate,'repetitions') || size(block.Entry.Result.TableData,3) ~= numel(ids{3})
    mask = any(mask,3); % A repetition summary belongs to the entire set.
end
blocks = {};
if all(mask(:))
    if ~canRefresh(name), return; end
    try
        part = rounded;
        for axis = 1:3
            if numel(ids{axis}) < size(part.Results,axis)
                part = selectDataAxis(part,axis,ids{axis});
            end
        end
        [~,part] = ResolveExperimentMetric(part,name,false);
        block.Entry.Result = part.Metrics(1).Result;
        checkLayout(block.Entry.Result,part);
        if ~isRecordedMeasurement(block.Entry), return; end
        block.Stamp = MetricProvenance(part,name);
        blocks = {block};
    catch
        % An unavailable implementation or reference invalidates only this piece.
    end
    return;
end
for axis = 1:3
    if size(mask,axis) == 1, continue; end
    rows = reshape(permute(mask,[axis,setdiff(1:3,axis)]),size(mask,axis),[]);
    cuts = find(any(rows(2:end,:) ~= rows(1:end-1,:),2)).';
    if isempty(cuts), continue; end
    edges = [0,cuts,size(rows,1)];
    selected.Problems = source.Problems(ids{1});
    for i = 1:numel(edges)-1
        local = edges(i)+1:edges(i+1);
        child = block;
        child.Index{axis} = ids{axis}(local);
        try
            if axis == 1, child.Stamp = sliceStamp(source,block,local); end
            child.Entry.Result = splitMetric(block.Entry.Result,selected,axis,local);
            pieces = precisionBlocks(child,source,rounded,changed);
            blocks = [blocks,pieces]; %#ok<AGROW>
        catch
            % A malformed optional plot must not prevent raw data processing.
        end
    end
    return;
end
end

function stamp = sliceStamp(data,block,indices)
% One block can cover just a subset of the problems in the archive.
stamp = block.Stamp;
name = block.Entry.Name;
if ~isstruct(stamp) || ...
        ~isscalar(stamp) || ~isfield(stamp,'Reference') || ~startsWith(stamp.Reference,'SHA256 ')
    return;
end
refs = selectProblemReferences(ResolveMTOReference(data),block.Index{1});
if strcmp(stamp.Reference,ReferenceIdentity(refs,name))
    stamp.Reference = ReferenceIdentity(selectProblemReferences(refs,indices),name);
end
end

function blocks = joinBlocks(blocks,data,forDisplay)
% A split on another axis may fragment one measured range. Only join
% disjoint ranges that have exactly the same coordinates on the other axes.
plots = {'ConvergeData','ParetoData'};
i = 1;
while i < numel(blocks)
    a = blocks{i};
    merged = false;
    for j = i+1:numel(blocks)
        b = blocks{j};
        if ~strcmp(a.Entry.Name,b.Entry.Name), continue; end
        dim = find(~cellfun(@isequal,a.Index,b.Index));
        if ~isscalar(dim), continue; end
        first = a;
        second = b;
        if first.Index{dim}(1) > second.Index{dim}(1)
            first = b;
            second = a;
        end
        if first.Index{dim}(end) >= second.Index{dim}(1), continue; end
        % Compact neighbouring blocks without spanning an intervening
        % source or discarding a plot needed by a later selection.
        if ~forDisplay && (first.Index{dim}(end)+1 ~= second.Index{dim}(1) || ...
                ~isequal(isfield(first.Entry.Result,plots),isfield(second.Entry.Result,plots)))
            continue;
        end
        first.Index{dim} = [first.Index{dim},second.Index{dim}];
        if LegacyHV.preserve(data,first.Entry.Name,first.Index), continue; end
        try
            if dim == 3 && summarizesRuns(first.Entry.Name)
                first.Entry.Result = blockSummary(data,first.Index,first.Entry.Name);
                first.Stamp = [];
            else
                first.Entry.Result = mergeMetrics({first.Entry.Result,second.Entry.Result},dim,first.Entry.Name);
                if ~isequaln(first.Stamp,second.Stamp), first.Stamp = []; end
            end
        catch
            % Conflicting reference points cannot share a table.
            continue;
        end
        blocks{i} = first;
        blocks(j) = [];
        merged = true;
        break;
    end
    if ~merged, i = i+1; end
end
end

function yes = summarizesRuns(name)
spec = MetricDefinition(name);
yes = strcmp(spec.Aggregate,'repetitions') && canRefresh(name);
end

function result = blockSummary(data,ids,name)
% A summary belongs to its exact set of repetitions.
subset.Problems = data.Problems(ids{1});
subset.Algorithms = data.Algorithms(ids{2});
subset.Reps = numel(ids{3});
subset.Results = data.Results(ids{:});
if isfield(data,'RunTimes'), subset.RunTimes = data.RunTimes(ids{:}); end
result = feval(name,subset);
end
