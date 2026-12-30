function [refs, recovered] = ResolveMTOReference(source, override)
% Resolve live problems or saved descriptors without calling stored functions.
if isa(source, 'Problem'), source = {source}; end
if iscell(source)
    problems = source;
else
    problems = num2cell(source.Problems);
    descriptors = savedDescriptors(source);
end
parts = cell(size(problems));
for i = 1:numel(problems)
    p = problems{i};
    if max(p.M) <= 1, continue; end
    if isa(p, 'Problem')
        tasks = p.getReference();
    else
        className = '';
        if ~isempty(descriptors) && isequal(descriptors(i).Name,p.Name)
            className = descriptors(i).Class;
        end
        tasks = readTaskReferences(p, className);
    end
    [tasks.Problem] = deal(i);
    parts{i} = tasks;
end
refs = [parts{:}];
recovered = false(size(refs));
if isstruct(source) && ~isempty(refs) && any(cellfun(@isempty,{refs.HVPoint}))
    [refs,recovered] = recoverArchivedReferences(source,refs);
end
if nargin > 1, refs = ApplyMTOReference(refs, override); end
end

function [refs,recovered] = recoverArchivedReferences(data,refs)
% Some legacy exports omit Fnc or Optimum. Use only task-aligned evidence
% from the original metric. Never replace a conflicting or invalid value.
recovered = false(size(refs));
if ~isfield(data,'Algorithms'), return; end
points = cell(size(refs));
explicit = false(size(refs));
if isfield(data.Problems,'ReferenceOverride')
    for p = 1:numel(data.Problems)
        spec = data.Problems(p).ReferenceOverride;
        if ~iscell(spec), continue; end
        for k = 1:numel(spec)
            ids = [refs.Problem] == p;
            if isfield(spec{k},'Task') && ~isempty(spec{k}.Task)
                ids = ids & [refs.Task] == spec{k}.Task;
            end
            explicit(ids) = true;
        end
    end
end
if isfield(data,'Metrics') && isstruct(data.Metrics) && all(isfield(data.Metrics,{'Name','Result'}))
    [refs,points] = readEvidence(data,refs,points,explicit);
end
if isfield(data,'Results')
    [blocks,names] = readPartialMetrics(data);
    for k = find(ismember(names,{'IGD','IGDp','HV_RefPoint'}))
        % Older merges can leave the only evidence in a rectangular slice.
        % Its row labels and task order are local to that slice.
        block = blocks{k};
        local.Problems = data.Problems(block.Index{1});
        local.Algorithms = data.Algorithms(block.Index{2});
        local.Metrics = block.Entry;
        ids = ismember([refs.Problem],block.Index{1});
        [refs(ids),points(ids)] = readEvidence(local,refs(ids),points(ids),explicit(ids));
    end
end
for i = 1:numel(refs)
    if isempty(refs(i).HVPoint) && ~isempty(points{i}) && ~isequal(points{i},false)
        refs(i).HVPoint = points{i};
        refs(i).HVSource = 'Archived HV_RefPoint';
        recovered(i) = true;
    end
end
end

function [refs,points] = readEvidence(data,refs,points,explicit)
expected = CreateMetricResult(data,'Max',false,true);
for name = {'IGD','IGDp','HV_RefPoint'}
    entries = data.Metrics(strcmp({data.Metrics.Name},name{1}));
    if ~isscalar(entries), continue; end
    stored = entries.Result;
    if ~IsMetricResult(stored) || numel(stored.ColumnName) ~= numel(data.Algorithms) || ...
            ~isfield(stored,'ParetoData') || ...
            ~isstruct(stored.ParetoData) || ~isscalar(stored.ParetoData) || ...
            ~isfield(stored.ParetoData,'Optimum') || ...
            ~isequal(stored.RowName(:),expected.RowName(:))
        continue;
    end
    rows = stored.ParetoData.Optimum;
    if ~iscell(rows) || numel(rows) ~= numel(refs), continue; end
    for i = 1:numel(refs)
        r = refs(i);
        x = rows{i};
        if explicit(i) || ~isempty(r.HVPoint) || ~isnumeric(x) || ~isreal(x) || ~ismatrix(x) || ...
                isempty(x) || size(x,2) ~= r.M || any(~isfinite(x),'all'), continue; end
        if strcmp(name{1},'HV_RefPoint')
            % 1.x used max(Optimum,[],1) and stored that original matrix.
            if ~isempty(r.Source), continue; end
            point = max(x,[],1);
            if isempty(points{i})
                points{i} = point;
            elseif ~isequaln(points{i},point)
                points{i} = false; % Disagreement across blocks is not a default.
            end
        elseif strcmp(r.FrontKind,'unknown') && size(r.Front,1)>1 && isequaln(r.Front,x)
            % A score alone cannot turn a single point into a front.
            r.FrontKind = 'known';
            r.Source = ['Legacy Optimum and ' name{1}];
            r.HVPoint = max(x,[],1);
            r.HVSource = 'Front maximum';
        end
        refs(i) = r;
    end
end
end

function descriptors = savedDescriptors(data)
descriptors = [];
if ~isfield(data,'Meta') || ~isstruct(data.Meta) || ~isscalar(data.Meta) || ...
        ~isfield(data.Meta,'Experiment'), return; end
exp = data.Meta.Experiment;
if ~isstruct(exp) || ~isscalar(exp) || ~isfield(exp,'Problems'), return; end
items = exp.Problems;
if isstruct(items) && numel(items)==numel(data.Problems) && all(isfield(items,{'Class','Name'}))
    descriptors = items;
end
end
