function groups = PlanMTODataMerge(inputs, dimension)
%PLANMTODATAMERGE Match the two axes that are not being concatenated.
% Every output is a dense block of observed runs. Keep unmatched rows and
% columns in separate blocks so that no zero, NaN or duplicate run is needed.
other = setdiff(1:3,dimension);
first = axisMap(inputs,other(1));
second = axisMap(inputs,other(2));
groups = struct('Inputs',{},'Selection',{});
for rows = memberships(first)
    present = find(first(rows{1}(1),:));
    % Restrict the column partition to datasets that contain these rows.
    for cols = memberships(second(:,present))
        ids = present(second(cols{1}(1),present) > 0);
        if isempty(ids), continue; end
        slices = cell(numel(ids),3);
        for k = 1:numel(ids)
            j = ids(k);
            slices{k,dimension} = 1:size(inputs{j}.Results,dimension);
            slices{k,other(1)} = first(rows{1},j).';
            slices{k,other(2)} = second(cols{1},j).';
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
if dimension == 3
    % Match a permuted list or a complete subset of a longer run by seed.
    % Keep positional matching for unknown, repeated or unrelated seeds.
    map = zeros(max(counts),numel(inputs));
    lists = cellfun(@seeds,inputs,'UniformOutput',false);
    [~,longest] = max(cellfun(@numel,lists));
    base = lists{longest};
    matched = cellfun(@(v)~isempty(v) && all(ismember(v,base)),lists);
    ordered = unique([lists{matched}],'stable');
    for j = 1:numel(inputs)
        positions = 1:counts(j);
        if matched(j)
            [~,positions] = ismember(lists{j},ordered);
        end
        map(positions,j) = 1:counts(j);
    end
    return;
end
fields = {'Problems','Algorithms'};
key = fields{dimension};
map = zeros(counts(1),numel(inputs));
map(:,1) = 1:counts(1);
if isscalar(inputs), return; end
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
            % An old file can omit a setting. Once known, require all later
            % contributors to agree so it cannot bridge conflicting runs.
            for field = fieldnames(values{k}).'
                keys{row}.(field{1}) = values{k}.(field{1});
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
    if isfield(right,name) && ~isequaln(left.(name),right.(name))
        same = false;
        return;
    end
end
end

function values = seeds(data)
shape = [numel(data.Problems),numel(data.Algorithms),data.Reps];
values = recordedSeeds(data,shape);
if isempty(values) && isfield(data,'Meta')
    % A mix of legacy Seeds and new Random.Seeds has no common field.
    % Only align by seed if every record has consistent evidence.
    meta = data.Meta;
    [valid,axes] = ReadMTODataSourceMap(meta,data);
    if ~valid, return; end
    raw = nan(size(meta.SourceIndex));
    for id = unique(meta.SourceIndex(:)).'
        leaf = meta.Sources{id};
        source = leaf.Fields;
        if isfield(leaf,'Meta'), source.Meta = leaf.Meta; end
        list = recordedSeeds(source,leaf.Shape);
        if isempty(list), return; end
        selected = meta.SourceIndex == id;
        idx = axes{3}(selected);
        if any(idx < 1 | idx > numel(list) | idx ~= fix(idx)), return; end
        raw(selected) = list(idx);
    end
    values = recordedSeeds(struct('Seeds',raw),shape);
end
if numel(unique(values)) ~= data.Reps, values = []; end
end

function values = recordedSeeds(data,shape)
values = [];
raw = [];
if isfield(data,'Meta') && isstruct(data.Meta) && isscalar(data.Meta)
    meta = data.Meta;
    if isfield(meta,'Random') && isstruct(meta.Random) && isscalar(meta.Random) && isfield(meta.Random,'Seeds')
        raw = meta.Random.Seeds;
    elseif isfield(meta,'Seeds')
        raw = meta.Seeds;
    end
end
if isempty(raw) && isfield(data,'Seeds'), raw = data.Seeds; end
if ~isnumeric(raw) || ~isreal(raw) || isempty(raw) || ~all(isfinite(raw(:))), return; end
if numel(raw) == shape(3)
    values = double(raw(:).');
elseif ndims(raw) <= 3 && isequal([size(raw,1),size(raw,2),size(raw,3)],double(shape(:).'))
    matrix = reshape(raw,[],shape(3));
    if all(matrix == matrix(1,:),'all'), values = double(matrix(1,:)); end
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
            values.Para = parameterKey(entry.Para);
        end
    else
        for field = {'T','M','D','N','maxFE','Lb','Ub','Optimum'}
            name = field{1};
            if ~isfield(entry,name) || isempty(entry.(name)), continue; end
            value = entry.(name);
            if strcmp(name,'Optimum')
                points = sensorMergePoints(entry);
                if ~isempty(points), value = points; end
                if isnumeric(value) && entry.T == 1, value = {value}; end
                if iscell(value), value = value(:).'; end
            end
            if isvector(value) && ~strcmp(name,'Optimum'), value = value(:).'; end
            if iscell(value) && ismember(name,{'Lb','Ub'})
                value = cellfun(@(v)v(:).',value,'UniformOutput',false);
            end
            values.(name) = value;
        end
        if compareRefs && max(entry.M) > 1 && isempty(sensorMergePoints(entry))
            % Two applications can share an Optimum but use different
            % fixed points or different declarations for a singleton.
            if ~isempty(refs)
                rows = refs([refs.Problem] == i);
                values.Reference = struct('Front',{rows.Front}, ...
                    'FrontKind',{rows.FrontKind},'HVPoint',{rows.HVPoint});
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
