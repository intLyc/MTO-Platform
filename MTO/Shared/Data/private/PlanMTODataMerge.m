function groups = PlanMTODataMerge(inputs, dimension)
%PLANMTODATAMERGE Match the two axes that are not being concatenated.
% Every output is a dense block of observed runs. Keep unmatched rows and
% columns in separate blocks so that no zero, NaN or duplicate run is needed.
other = setdiff(1:3,dimension);
first = axisMap(inputs,other(1));
groups = struct('Inputs',{},'Selection',{});
for rows = memberships(first)
    present = find(first(rows{1}(1),:));
    % An unrelated problem or algorithm must not choose this group's seeds.
    if other(2) == 3
        second = repetitionMap(inputs(present),other(1),first(rows{1},present));
    else
        second = axisMap(inputs(present),other(2));
    end
    for cols = memberships(second)
        local = find(second(cols{1}(1),:));
        ids = present(local);
        slices = cell(numel(ids),3);
        for k = 1:numel(ids)
            j = ids(k);
            slices{k,dimension} = 1:size(inputs{j}.Results,dimension);
            slices{k,other(1)} = first(rows{1},j).';
            slices{k,other(2)} = second(cols{1},local(k)).';
        end
        groups(end+1) = struct('Inputs',ids,'Selection',{slices}); %#ok<AGROW>
    end
end
% Shared blocks first. Within a block, preserve the first contributing
% dataset's order on the matched axes, and input order on the merge axis.
[~,order] = sort(arrayfun(@(g)numel(g.Inputs),groups),'descend');
groups = groups(order);
end

function blocks = memberships(map)
[~,~,id] = unique(map > 0,'rows','stable');
blocks = arrayfun(@(k)find(id == k),1:max(id),'UniformOutput',false);
end

function map = axisMap(inputs,dimension)
counts = cellfun(@(d)size(d.Results,dimension),inputs);
if isscalar(inputs), map = (1:counts(1)).'; return; end
fields = {'Problems','Algorithms'};
key = fields{dimension};
map = zeros(counts(1),numel(inputs));
map(:,1) = 1:counts(1);
items = inputs{1}.(key);
firstMeta = descriptors(inputs{1},key);
compareRefs = dimension == 1 && any(cellfun(@(d)isfield(d.Problems,'ReferenceOverride'),inputs));
names = {};
keys = {};
for j = 2:numel(inputs)
    next = inputs{j}.(key);
    nextMeta = descriptors(inputs{j},key);
    if isequaln(items(:),next(:)) && isequaln(firstMeta,nextMeta)
        map(1:counts(j),j) = 1:counts(j);
        continue;
    end
    if isempty(keys)
        [names,keys] = signatures(inputs{1},key,firstMeta,compareRefs);
    end
    [labels,values] = signatures(inputs{j},key,nextMeta,compareRefs);
    for k = 1:counts(j)
        % A repeated label maps to one unused occurrence, never to all of them.
        candidates = find(strcmp(names,labels{k}) & ~map(:,j).');
        match = find(cellfun(@(v)compatible(v,values{k}),keys(candidates)),1);
        if isempty(match)
            row = numel(keys)+1;
            keys{row} = values{k}; names{row} = labels{k};
        else
            row = candidates(match);
            % Fill missing settings. Keep the first observed value so a
            % sequence of near-equal fronts cannot drift across groups.
            for field = fieldnames(values{k}).'
                if ~isfield(keys{row},field{1})
                    keys{row}.(field{1}) = values{k}.(field{1});
                end
            end
        end
        map(row,j) = k;
    end
end
end

function same = compatible(left,right)
if isfield(left,'Conflicting') || isfield(right,'Conflicting')
    same = isequaln(left,right);
    return;
end
same = true;
for field = fieldnames(left).'
    name = field{1};
    if isfield(right,name) && ~sameSetting(name,left.(name),right.(name))
        same = false;
        return;
    end
end
end

function same = sameSetting(name,a,b)
same = isequaln(a,b);
if same, return; end
if startsWith(name,'Optimum')
    same = sameFront(a,b);
elseif startsWith(name,'Reference') && ~strcmp(name,'Reference')
    % Only resolved task references have these fields. Keep independent
    % HV points and different front declarations distinct.
    same = strcmp(a.FrontKind,b.FrontKind) && sameFront(a.Front,b.Front) && ...
        (isequaln(a.HVPoint,b.HVPoint) || ...
        (isequaln(a.HVPoint,max(a.Front,[],1)) && isequaln(b.HVPoint,max(b.Front,[],1))));
end
end

function same = sameFront(a,b)
% Allow a few double-precision rounding steps in the same ordered samples.
% A singleton Optimum may encode an independent point, so compare it exactly.
same = isa(a,'double') && isa(b,'double') && ismatrix(a) && ...
    size(a,1)>1 && size(a,2)>1 && isequal(size(a),size(b)) && ...
    all(isfinite(a(:))) && all(isfinite(b(:))) && ...
    all(abs(a(:)-b(:)) <= 8*eps(max(1,max(abs(a(:)),abs(b(:))))));
end

function map = repetitionMap(inputs,axis,selected)
% Start in recorded order. Only a complete, unique seed list shared by
% every selected record of a repetition can establish a different order.
counts = cellfun(@(d)double(d.Reps),inputs);
map = zeros(max(counts),numel(inputs));
lists = cell(size(inputs));
idx = {':',':',':'};
for j = 1:numel(inputs)
    map(1:counts(j),j) = 1:counts(j);
    if isscalar(inputs) || ~any(isfield(inputs{j},{'Meta','Seeds'})), continue; end
    [~,~,raw] = ReadRunMetadata(inputs{j});
    idx{axis} = selected(:,j);
    matrix = reshape(raw(idx{:}),[],counts(j));
    if all(matrix == matrix(1,:),'all') && numel(unique(matrix(1,:))) == counts(j)
        lists{j} = matrix(1,:);
    end
end
% Keep unrelated lists in positional order. Align permutations and complete
% subsets of each longer list in the first contributor's order.
remaining = cellfun(@numel,lists);
while nnz(remaining) > 1
    [~,longest] = max(remaining);
    base = lists{longest};
    matched = find(remaining > 0 & cellfun(@(v)all(ismember(v,base)),lists));
    if numel(matched) > 1
        ordered = unique([lists{matched}],'stable');
        for j = matched
            [~,positions] = ismember(lists{j},ordered);
            map(:,j) = 0;
            map(positions,j) = 1:counts(j);
        end
    end
    remaining(matched) = 0;
end
end

function values = descriptors(data,key)
n = numel(data.(key));
values = repmat({struct()},1,n);
if ~isfield(data,'Meta') || ~isstruct(data.Meta) || ~isscalar(data.Meta), return; end
meta = data.Meta;
entries = recorded(meta,key);
if numel(entries) == n
    % Compare intact descriptors directly in the common, already aligned case.
    values = entries;
    return;
end

% A previous merge with a legacy file can remove the common Experiment
% block. Recover the known settings from the contributing records without
% assigning those settings to the legacy file itself.
[valid,axes] = ReadMTODataSourceMap(meta,data);
if ~valid, return; end
dim = 1 + strcmp(key,'Algorithms');
sub = {':',':',':'};
for i = 1:n
    sub{dim} = i;
    ids = meta.SourceIndex(sub{:});
    local = axes{dim}(sub{:});
    pairs = unique([double(ids(:)),double(local(:))],'rows');
    for pair = pairs.'
        leaf = meta.Sources{pair(1)};
        if ~isfield(leaf,'Meta'), continue; end
        entries = recorded(leaf.Meta,key);
        j = pair(2);
        if ~(j >= 1 && j <= numel(entries) && j == fix(j)), continue; end
        known = descriptorSettings(entries(j));
        if ~compatible(values{i},known)
            values{i}.Conflicting = true;
            break;
        end
        for field = fieldnames(known).'
            values{i}.(field{1}) = known.(field{1});
        end
    end
end
end

function entries = recorded(meta,key)
entries = [];
if isstruct(meta) && isscalar(meta) && isfield(meta,'Experiment') && ...
        isstruct(meta.Experiment) && isscalar(meta.Experiment) && ...
        isfield(meta.Experiment,key) && isstruct(meta.Experiment.(key))
    entries = meta.Experiment.(key);
end
end

function value = descriptorSettings(entry)
value = struct();
for key = {'Name','Class','Application','TaskParameters','Parameters'}
    field = key{1};
    if ~isfield(entry,field) || isempty(entry.(field)), continue; end
    v = entry.(field);
    if ismember(field,{'Name','Class'})
        v = normalizeName(v);
    elseif strcmp(field,'Parameters') && isstruct(v) && all(isfield(v,{'Key','Value'}))
        % GUI display strings can round different parameters to the same value.
        v = parameterKey([{v.Key};{v.Value}]);
    end
    value.(field) = v;
end
end

function [names,keys] = signatures(data,key,meta,compareRefs)
items = data.(key);
refs = [];
if compareRefs
    try
        refs = ResolveMTOReference(data);
    catch
        % Preserve unreadable optional settings as opaque values.
        refs = [];
    end
end
if isstruct(meta)
    keys = arrayfun(@descriptorSettings,meta(:).','UniformOutput',false);
else
    keys = meta;
end
names = cell(1,numel(items));
for i = 1:numel(items)
    entry = items(i);
    values = keys{i};
    if isfield(entry,'Name') && ~isempty(entry.Name)
        names{i} = normalizeName(entry.Name);
    elseif isfield(values,'Name')
        names{i} = values.Name;
    else
        names{i} = '';
        values.Unlabelled = entry;
    end
    if isfield(values,'Name'), values = rmfield(values,'Name'); end
    if strcmp(key,'Algorithms')
        if isfield(entry,'Para') && ~isempty(entry.Para)
            values.Para = algorithmKey(entry.Para,values);
        end
    else
        points = LegacyHV.mergePoints(entry);
        for field = {'T','M','D','N','maxFE','Lb','Ub','Optimum'}
            name = field{1};
            if ~isfield(entry,name) || isempty(entry.(name)), continue; end
            value = entry.(name);
            if strcmp(name,'Optimum')
                if ~isempty(points), value = points; end
                if isnumeric(value) && entry.T == 1, value = {value}; end
                if iscell(value) && numel(value) <= entry.T
                    % Empty task slots in an older file supply no evidence.
                    % Keep each observed value in the accumulated signature.
                    for t = 1:numel(value)
                        if ~isempty(value{t}), values.(sprintf('Optimum%d',t)) = value{t}; end
                    end
                    continue;
                end
            end
            if isvector(value) && ~strcmp(name,'Optimum'), value = value(:).'; end
            % Problem.M defaults to 1. Some suites specify one 1 per task.
            if strcmp(name,'M') && numel(value)==entry.T && all(value(:)==1)
                value = 1;
            end
            if iscell(value) && ismember(name,{'Lb','Ub'})
                value = cellfun(@(v)v(:).',value,'UniformOutput',false);
            end
            values.(name) = value;
        end
        if compareRefs && isfield(entry,'M') && max(entry.M) > 1 && isempty(points)
            % Two applications can share an Optimum but use different
            % fixed points or different declarations for a singleton.
            if ~isempty(refs)
                rows = refs([refs.Problem] == i);
                for r = rows
                    if isempty(r.HVPoint) && (isempty(r.Source) || strcmp(r.Source,'Unverified Optimum'))
                        continue;
                    end
                    values.(sprintf('Reference%d',r.Task)) = struct('Front',r.Front, ...
                        'FrontKind',r.FrontKind,'HVPoint',r.HVPoint);
                end
            elseif isfield(entry,'ReferenceOverride')
                values.Reference = entry.ReferenceOverride;
            else
                values.Reference = [];
            end
        end
    end
    keys{i} = values;
end
end

function value = normalizeName(value)
if ischar(value) || isStringScalar(value)
    value = lower(strrep(strtrim(char(value)),'-','_'));
end
end

function key = algorithmKey(pairs,settings)
key = parameterKey(pairs);
if ~isfield(settings,'Parameters') || ~iscell(key) || size(key,1) ~= 2, return; end
saved = settings.Parameters;
if ~iscell(saved) || size(saved,1) ~= 2, return; end
% ExperimentParameters can retain more digits than the num2str display
% in Para. Use them only when the saved scalar explains that exact display.
for k = 1:size(key,2)
    name = key{1,k};
    shown = key{2,k};
    if ~ischar(name) || ~isnumeric(shown) || ~isscalar(shown), continue; end
    j = find(strcmp(name,saved(1,:)));
    if ~isscalar(j), continue; end
    exact = saved{2,j};
    if isnumeric(exact) && isscalar(exact) && isreal(exact) && isfinite(exact) && ...
            exact ~= shown && str2double(num2str(exact)) == shown
        key{2,k} = exact;
    end
end
end

function key = parameterKey(pairs)
key = pairs;
if isempty(pairs), key = {}; return; end
if isstring(pairs), pairs = cellstr(pairs); end
if ~iscell(pairs) || mod(numel(pairs),2), return; end
key = reshape(pairs,2,[]);
for k = 1:size(key,2)
    label = key{1,k};
    if ~ischar(label) && ~isStringScalar(label), key = pairs; return; end
    key{1,k} = normalizeName(strtok(char(label),':'));
    v = key{2,k};
    if ischar(v) || isStringScalar(v)
        v = strtrim(char(v));
        parts = regexp(v,'\s*[,;]\s*|\s+','split');
        num = str2double(parts);
        if isreal(num) && all(isfinite(num)), v = num; end
    end
    if isnumeric(v) && isvector(v), v = v(:).'; end
    key{2,k} = v;
end
if numel(unique(key(1,:))) == size(key,2)
    [~,order] = sort(key(1,:));
    key = key(:,order);
end
end
