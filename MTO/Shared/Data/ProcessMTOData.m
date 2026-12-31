function [output, info] = ProcessMTOData(input, operation, argument, preserveHistory)
% Transform value copies of MTOData; source datasets are never modified.
% Split/merge dimensions: 1 = problems, 2 = algorithms, 3 = repetitions.
% Relative metrics are discarded; absolute metrics follow the same transformation.

if nargin < 4, preserveHistory = false; end
if strcmp(operation, 'merge')
    validateattributes(argument, {'numeric'}, {'scalar', 'integer', '>=', 1, '<=', 3});
    if ~iscell(input) || isempty(input)
        error('MToP:MergeSelection', 'Provide a nonempty cell array of datasets.');
    end
    sources = input(:).';
else
    sources = {input};
end
shortest = Inf;
longest = 0;
hasDec = false;
missingDec = false;
unaligned = cell(size(sources));
for i = 1:numel(sources)
    layout = ValidateMTOData(sources{i});
    shortest = min(shortest, min(layout.HistoryLengths(:)));
    longest = max(longest, max(layout.HistoryLengths(:)));
    hasDec = hasDec || any(layout.DecisionLengths(:) > 0);
    missingDec = missingDec || any(layout.DecisionLengths(:) == 0);
    unaligned{i} = layout.UnalignedDec;
    if hasPartialDec(sources{i})
        partial = sources{i}.Meta.PartialDec;
        hasDec = hasDec || any([partial.Position] > 0);
        unaligned{i} = reshape([partial.Unaligned], size(partial));
    end
end
switch operation
    case 'merge'
        if numel(sources) > 1
            sources = cellfun(@recoverArchivedPoints,sources,'UniformOutput',false);
        end
        groups = PlanMTODataMerge(sources, argument);
        blocks = cell(1,numel(groups));
        downsampled = false;
        dropped = false;
        for k = 1:numel(groups)
            group = groups(k);
            parts = sources(group.Inputs);
            masks = unaligned(group.Inputs);
            for j = 1:numel(parts)
                for axis = 1:3
                    ids = group.Selection{j,axis};
                    if isequal(ids,1:size(parts{j}.Results,axis)), continue; end
                    parts{j} = selectData(parts{j},axis,ids);
                    sub = {':',':',':'}; sub{axis} = ids;
                    masks{j} = masks{j}(sub{:});
                end
            end
            if numel(parts) == 1
                blocks{k} = parts{1};
            else
                % Only histories that share an output block need alignment.
                low = shortest; high = longest;
                if numel(groups) > 1
                    lengths = cellfun(@(d)arrayfun(@(r)size(r.CV,2),d.Results(:)),parts,'UniformOutput',false);
                    lengths = vertcat(lengths{:});
                    low = min(lengths); high = max(lengths);
                end
                % A limit at least as large as every history keeps the raw
                % arrays and FE coordinates untouched, without padding.
                if preserveHistory, low = high; end
                blocks{k} = mergeData(parts,argument,low,masks,preserveHistory);
                downsampled = downsampled || high > low;
                dropped = dropped || (~isfield(blocks{k}.Results,'Dec') && ...
                    any(cellfun(@(d)isfield(d.Results,'Dec'),parts)));
            end
            groups(k).Shape = [numel(blocks{k}.Problems),numel(blocks{k}.Algorithms),blocks{k}.Reps];
        end
        if isscalar(blocks), output = blocks{1}; else, output = blocks; end
    case 'selectproblems'
        % Reports use the same aligned metadata and cache slices as Split.
        validateattributes(argument,{'numeric'},{'vector','integer','>=',1,'<=',numel(input.Problems)});
        output = selectData(input,1,argument);
    case 'split'
        validateattributes(argument, {'numeric'}, {'scalar', 'integer', '>=', 1, '<=', 3});
        output = cell(1,size(input.Results,argument));
        for i = 1:numel(output)
            output{i} = selectData(input,argument,i);
        end
    case 'reduce'
        validateattributes(argument, {'numeric'}, {'scalar', 'integer', 'positive', 'finite'});
        if longest > argument
            output = reduceData(clearMetrics(input), argument, unaligned{1});
            changed = layout.HistoryLengths > argument;
            output = ProcessDataMeta(sources, output, 'reduce', argument, argument, changed);
            output = keepDecisionLayout(output, unaligned{1});
        else
            output = input;
        end
        output = ProcessDataMetrics(sources, output, 'reduce', argument);
    case 'precision'
        validateattributes(argument, {'numeric'}, {'scalar', 'integer', 'finite'});
        output = input;
        changed = false(size(input.Results));
        % Round objectives and violations only; keep decisions and times intact.
        for i = 1:numel(output.Results)
            if iscell(output.Results(i).Obj)
                output.Results(i).Obj = cellfun(@(value) round(value, -argument), ...
                    output.Results(i).Obj, 'UniformOutput', false);
            else
                output.Results(i).Obj = round(output.Results(i).Obj, -argument);
            end
            output.Results(i).CV = round(output.Results(i).CV, -argument);
            changed(i) = ~isequaln(input.Results(i).Obj,output.Results(i).Obj) || ...
                ~isequaln(input.Results(i).CV,output.Results(i).CV);
        end
        if any(changed(:))
            output = ProcessDataMeta(sources, output, 'precision', argument, [], changed);
            output = ProcessDataMetrics(sources, output, 'precision', argument, changed);
        else
            % Preserve absolute and partial observations without resampling.
            % Relative metrics are still invalidated by data processing.
            output = ProcessDataMetrics(sources, input, 'reduce', Inf);
        end
    otherwise
        error('MToP:UnknownDataOperation', 'Unknown data operation: %s.', operation);
end
if nargout > 1
    if strcmp(operation,'merge')
        info.Groups = groups;
        info.Downsampled = downsampled;
        info.DroppedDec = dropped;
    else
        info.Downsampled = strcmp(operation,'reduce') && longest > argument;
        info.DroppedDec = false;
    end
    info.PartialDec = hasDec && missingDec;
    info.UnalignedDec = any(cellfun(@(mask) any(mask(:)), unaligned));
end
end

function data = selectData(input, dimension, index)
% Slice all record-aligned fields in the same order, including cached metrics.
data = selectDataAxis(input,dimension,index);
data = restoreDecisions(data);
data = ProcessDataMetrics({input},data,'split',dimension,index);
end

function data = clearMetrics(data)
% Metrics may depend on all algorithms/repetitions, even when stored per row.
if isfield(data, 'Metrics')
    data = rmfield(data, 'Metrics');
end
end

function data = reduceData(data, count, unaligned)
partial = hasPartialDec(data);
for i = 1:numel(data.Results)
    record = data.Results(i);
    original = size(record.CV, 2);
    if original <= count, continue; end
    if iscell(record.Obj)
        record.Obj = cellfun(@(value) SampleDataHistory(value, 1, count), ...
            record.Obj, 'UniformOutput', false);
    else
        record.Obj = SampleDataHistory(record.Obj, 2, count);
    end
    record.CV = SampleDataHistory(record.CV, 2, count);
    % Older GUIs could sample objectives independently of decisions. Keep
    % the original Dec history if its checkpoint mapping is unknown.
    if isfield(record, 'Dec') && ~unaligned(i)
        record.Dec = SampleDataHistory(record.Dec, 2, count);
    elseif partial && ~unaligned(i)
        value = data.Meta.PartialDec(i).Value;
        data.Meta.PartialDec(i).Value = SampleDataHistory(value, 2, count);
    end
    data.Results(i) = record;
end
end

function data = keepDecisionLayout(data, mask)
% A reduction can make two independent histories coincidentally equal in
% length. Preserve that distinction across save/load and later reductions.
if ~isfield(data.Results,'Dec') || ~any(mask(:)), return; end
if any(arrayfun(@(r) size(r.Dec,2) == size(r.CV,2), data.Results(mask)))
    if isfield(data,'Meta') && ~(isstruct(data.Meta) && isscalar(data.Meta))
        data.Meta = struct('Original', {data.Meta});
    end
    data.Meta.UnalignedDec = mask;
end
end

function tf = hasPartialDec(data)
tf = ~isfield(data.Results,'Dec') && isfield(data,'Meta') && isstruct(data.Meta) && ...
    isscalar(data.Meta) && isfield(data.Meta,'PartialDec') && ...
    isstruct(data.Meta.PartialDec) && isequal(size(data.Meta.PartialDec),size(data.Results)) && ...
    all(isfield(data.Meta.PartialDec,{'Position','Value','Unaligned'}));
end

function data = restoreDecisions(data)
% A legacy mixed merge omits Results.Dec. Restore the original field once
% a slice contains only records that had it, including empty Dec arrays.
if ~hasPartialDec(data), return; end
part = data.Meta.PartialDec;
positions = [part.Position];
if all(positions > 0)
    [data.Results.Dec] = part.Value;
    last = numel(fieldnames(data.Results));
    pos = positions(1);
    if pos < last
        data.Results = orderfields(data.Results, [1:pos-1 last pos:last-1]);
    end
    data = keepDecisionLayout(data, reshape([part.Unaligned],size(part)));
elseif any(positions > 0)
    return;
end
data.Meta = rmfield(data.Meta,'PartialDec');
end

function data = mergeData(inputs, dimension, count, unaligned, preserveHistory)
% Apply the history limit independently to each repetition.
saveDec = all(cellfun(@(data) isfield(data.Results, 'Dec'), inputs));
mixed = ~saveDec && any(cellfun(@(d) isfield(d.Results,'Dec') || hasPartialDec(d), inputs));
records = cell(size(inputs));
decisions = cell(size(inputs));
for i = 1:numel(inputs)
    part = reduceData(clearMetrics(inputs{i}), count, unaligned{i});
    if mixed
        if hasPartialDec(part)
            decisions{i} = part.Meta.PartialDec;
        elseif isfield(part.Results,'Dec')
            position = find(strcmp(fieldnames(part.Results),'Dec'));
            values = reshape({part.Results.Dec},size(part.Results));
            decisions{i} = struct('Position',position,'Value',values,'Unaligned',num2cell(unaligned{i}));
            part.Results = rmfield(part.Results, 'Dec');
        else
            decisions{i} = repmat(struct('Position',0,'Value',[],'Unaligned',false),size(part.Results));
        end
    end
    records{i} = part.Results;
end
data = clearMetrics(inputs{1});
times = cellfun(@(d) d.RunTimes, inputs, 'UniformOutput', false);
data.Results = concatenateStructs(records, dimension);
data.RunTimes = cat(dimension, times{:});
switch dimension
    case 1
        parts = cellfun(@(d) d.Problems(:).', inputs, 'UniformOutput', false);
        data.Problems = concatenateStructs(parts, 2);
    case 2
        parts = cellfun(@(d) d.Algorithms(:).', inputs, 'UniformOutput', false);
        data.Algorithms = concatenateStructs(parts, 2);
    case 3
        for i = 2:numel(inputs)
            data.Reps = data.Reps + inputs{i}.Reps;
        end
end
if dimension ~= 1, data = completeReferences(data,inputs); end
data = ProcessDataMeta(inputs, data, 'merge', dimension, count);
if any(cellfun(@hasMixedSensorHV,inputs)) || (dimension ~= 1 && ~isempty(sensorIndices(data)))
    [masks,current] = cellfun(@sensorHistory,inputs,'UniformOutput',false);
    mask = cat(dimension,masks{:});
    % Missing settings are not evidence of a corrected reference.
    if dimension ~= 1, mask = mask & any(cat(2,current{:}),2); end
    data = setSensorHistory(data,mask);
end
if mixed, data.Meta.PartialDec = cat(dimension, decisions{:}); end
data = keepDecisionLayout(data, cat(dimension, unaligned{:}));
% A legacy metric may have an independently sampled history.
if preserveHistory, count = Inf; end
data = ProcessDataMetrics(inputs, data, 'merge', dimension, count);
ValidateMTOData(data);
end

function data = completeReferences(data,inputs)
% Only matched problems reach here. Keep the first descriptor and fill
% missing task references without borrowing another file's function handles.
if ~isfield(data.Problems,'M') || ~any([data.Problems.M] > 1), return; end
try
    base = ResolveMTOReference(struct('Problems',data.Problems));
catch
    return; % Preserve unreadable optional descriptors as supplied.
end
missing = arrayfun(@(r) isempty(r.HVPoint) && (isempty(r.Source) || ...
    strcmp(r.Source,'Unverified Optimum')),base);
if ~any(missing), return; end
tasks = base;
for j = 1:numel(inputs)
    try
        refs = ResolveMTOReference(inputs{j});
    catch
        continue;
    end
    if numel(refs) ~= numel(tasks), continue; end
    for k = find(missing)
        r = refs(k);
        if isempty(r.HVPoint) && ~strcmp(r.FrontKind,'known'), continue; end
        if ~isempty(base(k).Source) && ~isequaln(base(k).Front,r.Front), continue; end
        tasks(k) = r;
        missing(k) = false;
        if ~isempty(base(k).Source), continue; end
        p = r.Problem;
        if ~isfield(data.Problems,'Optimum') || isempty(data.Problems(p).Optimum)
            data.Problems(p).Optimum = cell(1,data.Problems(p).T);
        end
        if strcmp(r.FrontKind,'known') && size(r.Front,1) > 1
            data.Problems(p).Optimum{r.Task} = r.Front;
        else
            data.Problems(p).Optimum{r.Task} = r.HVPoint;
        end
    end
    if ~any(missing), break; end
end
for p = unique([tasks(~missing).Problem])
    rows = [tasks.Problem] == p;
    if isequaln(tasks(rows),base(rows)), continue; end
    % A bare matrix needs explicit evidence before it can support IGD.
    original = data.Problems(p);
    if isfield(original,'ReferenceOverride'), original.ReferenceOverride = []; end
    extra = TaskReferenceOverrides(tasks(rows),readTaskReferences(original,''));
    if ~isempty(extra), data.Problems(p).ReferenceOverride = extra; end
end
end

function indices = sensorIndices(data)
indices = [];
if ~isfield(data.Problems,'Name'), return; end
names = {data.Problems.Name};
indices = find(strcmpi(names,'MOSCP') | strcmpi(names,'MOSCP2'));
end

function data = recoverArchivedPoints(data)
% Resolve each source before grouping, while its task labels and caches
% still agree. Only fill absent task slots in the working copy.
if (~isfield(data,'Metrics') || isempty(data.Metrics)) && ...
        (~isfield(data,'Meta') || ~isfield(data.Meta,'PartialMetrics')), return; end
try
    [refs,recovered] = ResolveMTOReference(data);
catch
    % Unreadable optional metadata must not prevent a raw merge.
    return;
end
if isempty(refs), return; end
for r = refs(recovered)
    problem = data.Problems(r.Problem);
    if ~isfield(problem,'Optimum') || isempty(problem.Optimum)
        data.Problems(r.Problem).Optimum = cell(1,problem.T);
    end
    values = data.Problems(r.Problem).Optimum;
    if iscell(values) && (numel(values)<r.Task || isempty(values{r.Task}))
        data.Problems(r.Problem).Optimum{r.Task} = r.HVPoint;
    end
end
end

function [mask,current] = sensorHistory(data)
% A previously split or merged source need not carry its original Problems.
mask = false(size(data.Results));
current = false(numel(data.Problems),1);
if hasMixedSensorHV(data), mask = data.Meta.LegacySensorHV; end
for p = 1:numel(data.Problems)
    [points, legacy] = sensorMergePoints(data.Problems(p));
    current(p) = ~isempty(points) && ~legacy;
    if legacy, mask(p,:,:) = true; end
end
end

function combined = concatenateStructs(parts, dimension)
% Keep the first source's field order and append additional optional fields.
names = cellfun(@fieldnames, parts, 'UniformOutput', false);
fields = unique(vertcat(names{:}), 'stable');
for i = 1:numel(parts)
    if isequal(names{i}, fields), continue; end
    part = parts{i};
    for key = reshape(setdiff(fields, names{i}),1,[])
        [part.(key{1})] = deal([]);
    end
    parts{i} = orderfields(part, fields);
end
combined = cat(dimension, parts{:});
end
