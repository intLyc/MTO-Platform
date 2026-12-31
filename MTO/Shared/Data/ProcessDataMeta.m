function data = ProcessDataMeta(inputs, data, operation, argument, index, changed)
%PROCESSDATAMETA Follow the original problem, algorithm and repetition order.
%   A merged dataset keeps only shared settings and correctly aligned arrays
%   at the top level. Sources preserves each input's own extension fields.
event = struct('Operation', operation, 'Argument', argument);
if strcmp(operation, 'merge')
    data = mergeMeta(inputs, data, argument, index);
    event.HistoryLimit = index;
elseif strcmp(operation, 'split')
    slice = {':', ':', ':'};
    slice{argument} = index;
    data = selectRecords(data, resultShape(inputs{1}), slice);
elseif strcmp(operation, 'reduce')
    data = sampleCheckpoints(data, resultShape(inputs{1}), index);
end
if ~isfield(data, 'Meta') || ~isstruct(data.Meta) || ~isscalar(data.Meta), return; end
meta = data.Meta;
switch operation
    case 'split'
        event.Index = index;
        [meta, mapped] = splitMeta(meta, inputs{1}, argument, index);
        if mapped
            [meta, data] = projectSource(meta, data);
        end
    case 'reduce'
        meta = reduceMeta(meta, inputs{1}, index);
end
% A later merge replaces the top-level operation list. Keep evidence of
% changes on the affected sources as well, without marking unrelated runs.
if ismember(operation,{'precision','reduce'}) && ReadMTODataSourceMap(meta,data)
    if nargin < 6, changed = true(size(data.Results)); end
    affected = reshape(unique(meta.SourceIndex(changed)),1,[]);
    for id = affected
        if strcmp(operation,'reduce')
            leaf = meta.Sources{id};
            meta.Sources{id}.Fields = sampleCheckpoints(leaf.Fields, leaf.Shape, index);
        end
        if ~isfield(meta.Sources{id},'Meta'), continue; end
        original = meta.Sources{id}.Meta;
        if ~isstruct(original) || ~isscalar(original), continue; end
        if ~isfield(original,'Processing'), original.Processing = {}; end
        if iscell(original.Processing)
            original.Processing{end+1} = event;
            meta.Sources{id}.Meta = original;
        end
    end
    event.AffectedSources = affected;
end
if ~isfield(meta, 'Processing')
    meta.Processing = {};
elseif ~iscell(meta.Processing)
    meta.Processing = {meta.Processing};
end
meta.Processing{end+1} = event;
data.Meta = meta;
end

function [meta, data] = projectSource(meta, data)
% A mixed merge may have no shared seeds or settings. Once a slice belongs
% to a single source, expose just its applicable settings and extensions.
active = unique(meta.SourceIndex(:));
unused = setdiff(1:numel(meta.Sources),active);
meta.Sources(unused) = {[]};
if numel(active) ~= 1, return; end
source = meta.Sources{active};
% Within one source the local coordinates follow the three result axes.
axes = cell(1,3);
for k = 1:3
    sub = {1,1,1};
    sub{k} = ':';
    axes{k} = reshape(meta.SourceAxes{k}(sub{:}),1,[]);
    % Reordered subsets may not share a seed or configuration per axis.
    shape = [1 1 1];
    shape(k) = numel(axes{k});
    if any(meta.SourceAxes{k} ~= reshape(axes{k},shape),'all'), return; end
end
fields = selectRecords(source.Fields, source.Shape, axes);
for field = fieldnames(fields).'
    data.(field{1}) = fields.(field{1});
end
if isfield(source,'Problems'), data.Problems = source.Problems(axes{1}); end
if isfield(source,'Algorithms'), data.Algorithms = source.Algorithms(axes{2}); end
if ~isfield(source,'Meta') || ~isstruct(source.Meta) || ~isscalar(source.Meta), return; end
original = source.Meta;
for field = {'SchemaVersion','PlatformVersion','MATLABVersion','CreatedAt','RunMode','Environment'}
    key = field{1};
    if isfield(original,key), meta.(key) = original.(key); end
end
if isfield(original,'Seeds')
    restored = selectRecords(original,source.Shape,axes);
    meta.Seeds = restored.Seeds;
end
if isfield(original,'Random')
    meta.Random = selectRecords(original.Random,source.Shape,axes);
end
if isfield(original,'Experiment')
    block = select(original.Experiment,'Problems',source.Shape(1),axes{1});
    meta.Experiment = select(block,'Algorithms',source.Shape(2),axes{2});
end
end

function [meta, mapped] = splitMeta(meta, source, dimension, index)
slice = {':', ':', ':'};
slice{dimension} = index;
[mapped, axes] = ReadMTODataSourceMap(meta, source);
if ~mapped && ~isfield(meta,'Sources') && isfield(meta,'SchemaVersion') && ...
        isequal(meta.SchemaVersion,2) && all(isfield(meta,{'Experiment','Random'}))
    % Record the original axes on the first split. Sibling parts then point
    % back to one replayable experiment, even after reordering or saving.
    shape = resultShape(source);
    aligned = {'History','UnalignedDec','PartialDec','PartialMetrics','MetricCache'};
    leaf.Meta = rmfield(meta,intersect(fieldnames(meta),aligned));
    leaf.Shape = shape;
    leaf.Fields = extensions(source);
    meta.Sources = {leaf};
    meta.SourceIndex = ones(size(source.Results));
    [meta.SourceAxes{1:3}] = ndgrid(uint32(1:shape(1)),uint32(1:shape(2)),uint32(1:shape(3)));
    axes = meta.SourceAxes;
    mapped = true;
end
if mapped
    meta.SourceIndex = meta.SourceIndex(slice{:});
    for k = 1:3
        meta.SourceAxes{k} = axes{k}(slice{:});
    end
end
for field = {'History', 'UnalignedDec', 'PartialDec'}
    key = field{1};
    if isfield(meta, key) && isequal(size(meta.(key)), size(source.Results))
        meta.(key) = meta.(key)(slice{:});
    end
end
% Older runners stored a P-by-A-by-R seed grid even under Meta.Random.
shape = resultShape(source);
meta = selectRecords(meta,shape,slice);
if isfield(meta,'Random'), meta.Random = selectRecords(meta.Random,shape,slice); end
if dimension ~= 3 && isfield(meta, 'Experiment')
    fields = {'Problems', 'Algorithms'};
    key = fields{dimension};
    meta.Experiment = select(meta.Experiment, key, numel(source.(key)), index);
end
end

function block = select(block, key, count, index)
if isstruct(block) && isscalar(block) && isfield(block, key) && numel(block.(key)) == count
    block.(key) = block.(key)(index);
end
end

function meta = reduceMeta(meta, source, count)
if ~isfield(meta, 'History') || ~isstruct(meta.History) || ...
        ~isequal(size(meta.History), size(source.Results))
    return;
end
for field = {'CheckpointIndices','CheckpointFE','TaskCheckpointFE'}
    key = field{1};
    if ~isfield(meta.History, key), continue; end
    for i = 1:numel(meta.History)
        values = meta.History(i).(key);
        n = size(source.Results(i).CV, 2);
        if isempty(values), continue; end
        if size(values, 2) == n
            meta.History(i).(key) = SampleDataHistory(values, 2, count);
        elseif iscolumn(values) && numel(values) == n
            meta.History(i).(key) = SampleDataHistory(values, 1, count);
        end
    end
end
end

function extra = extensions(source)
standard = {'Problems','Algorithms','Reps','RunTimes','Results','Metrics','Meta'};
extra = rmfield(source,intersect(standard,fieldnames(source)));
end

function data = mergeMeta(inputs, data, dimension, count)
fields = cell(size(inputs));
hasMeta = false;
capacity = ones(size(inputs));
mapped = false(size(inputs));
coordinates = cell(size(inputs));
for i = 1:numel(inputs)
    source = inputs{i};
    fields{i} = extensions(source);
    fields{i} = sampleCheckpoints(fields{i}, resultShape(source), count);
    hasMeta = hasMeta || isfield(source, 'Meta');
    if isfield(source,'Meta')
        [mapped(i),coordinates{i}] = ReadMTODataSourceMap(source.Meta,source);
    end
    if mapped(i), capacity(i) = numel(source.Meta.Sources); end
end
% When equivalent labels or optional descriptors differ, a split must be
% able to recover the original spelling and fields of each contributing run.
different = false(1,2);
descriptors = {'Problems','Algorithms'};
for k = setdiff(1:2,dimension)
    key = descriptors{k};
    different(k) = any(cellfun(@(d)~isequaln(d.(key)(:),data.(key)(:)),inputs));
end
hasMeta = hasMeta || any(different);
[data, fields] = mergeRecordFields(data, fields, inputs, dimension);
% Keep identical extensions as-is. Conflicts have no defined merge axis.
shared = commonFields(fields);
if ~hasMeta && all(cellfun(@(x) isequaln(x, shared), fields)), return; end
data = rmfield(data, setdiff(fieldnames(fields{1}), fieldnames(shared)));
sources = cell(1,min(sum(capacity),numel(data.Results)));
origins = cell(size(sources));
prior = zeros(1,max(capacity));
n = 0;
metas = cell(size(inputs));
indices = cell(size(inputs));
axes = cell(3,numel(inputs));
for i = 1:numel(inputs)
    source = inputs{i};
    extra = rmfield(fields{i},fieldnames(shared));
    metas{i} = struct();
    if isfield(source,'Meta') && isstruct(source.Meta) && isscalar(source.Meta)
        metas{i} = reduceMeta(source.Meta, source, count);
    end
    if mapped(i)
        % Reuse the leaves. Never put an entire merged source tree inside
        % another source, including when a split is merged back in order.
        ids = source.Meta.SourceIndex;
        remap = zeros(1,numel(source.Meta.Sources));
        retain = any(different) || ~isempty(fieldnames(extra));
        for id = unique(ids(:)).'
            leaf = source.Meta.Sources{id};
            leaf.Fields = sampleCheckpoints(leaf.Fields, leaf.Shape, count);
            if retain
                leaf = retainSourceFields(leaf,source,coordinates{i},id,extra,descriptors(different));
            end
            match = prior(id);
            if isfield(leaf,'SourceID') && ischar(leaf.SourceID) && ~isempty(leaf.SourceID)
                % Saving two slices separately creates distinct instances of
                % the same anonymous problem handles. Compare their stored
                % origin and settings instead of handle identity.
                match = 0;
                for candidate = find(strcmp(origins(1:n),leaf.SourceID))
                    if isequaln(withoutHandles(sources{candidate}),withoutHandles(leaf))
                        match = candidate;
                        break;
                    end
                end
            elseif match && ~isequaln(sources{match},leaf)
                match = 0;
            end
            if ~match
                n = n + 1;
                sources{n} = leaf;
                if isfield(leaf,'SourceID'), origins{n} = leaf.SourceID; end
                match = n;
            end
            prior(id) = match;
            remap(id) = match;
        end
        indices{i} = reshape(remap(ids),size(ids));
        axes(:,i) = coordinates{i};
        continue;
    end
    % Distinct input datasets always get distinct first-generation IDs.
    leaf = struct();
    leaf.Fields = extra;
    leaf.Shape = resultShape(source);
    leaf.Meta = struct();
    for k = find(different)
        leaf.(descriptors{k}) = source.(descriptors{k});
    end
    if different(1) && isfield(source.Problems,'Fnc')
        % A per-source label survives MAT round trips without evaluating a
        % saved function, creating a file or consuming the experiment RNG.
        [~,leaf.SourceID] = fileparts(tempname);
    end
    if isfield(source, 'Meta')
        leaf.Meta = source.Meta;
        if isstruct(source.Meta) && isscalar(source.Meta)
            % Partial scores and decisions follow their own record axes.
            if isfield(source.Meta,'PartialMetrics')
                leaf.Meta = rmfield(leaf.Meta,'PartialMetrics');
            end
            if isfield(source.Meta,'PartialDec') && isstruct(source.Meta.PartialDec) && ...
                    all(isfield(source.Meta.PartialDec,{'Position','Value','Unaligned'}))
                leaf.Meta = rmfield(leaf.Meta,'PartialDec');
            end
        end
    end
    n = n + 1;
    sources{n} = leaf;
    indices{i} = repmat(n, size(source.Results));
    [axes{:,i}] = ndgrid(uint32(1:leaf.Shape(1)),uint32(1:leaf.Shape(2)),uint32(1:leaf.Shape(3)));
end
meta = commonFields(metas, {'Sources','SourceIndex','SourceAxes','History','UnalignedDec', ...
    'PartialDec','PartialMetrics','Random','Experiment','Processing'});
meta.Sources = sources(1:n);
meta.SourceIndex = cat(dimension, indices{:});
for k = 1:3
    meta.SourceAxes{k} = cat(dimension,axes{k,:});
end
% A missing history is an unknown record, never a copy of its neighbour.
present = cellfun(@(m,d) isfield(m,'History') && isstruct(m.History) && ...
    isequal(size(m.History),size(d.Results)), metas, inputs);
if any(present)
    histories = cell(size(inputs));
    names = {};
    for i = find(present)
        names = union(names, fieldnames(metas{i}.History), 'stable');
    end
    if ~isempty(names)
        blank = cell2struct(cell(numel(names),1), names, 1);
        for i = 1:numel(inputs)
            if ~present(i)
                histories{i} = repmat(blank, size(inputs{i}.Results));
                continue;
            end
            h = metas{i}.History;
            for key = reshape(setdiff(names,fieldnames(h)),1,[])
                [h.(key{1})] = deal([]);
            end
            histories{i} = orderfields(h, blank);
        end
        meta.History = cat(dimension, histories{:});
    end
end
keys = {'Problems','Algorithms','Seeds'};
axis = keys{dimension};
meta = mergeSeeds(meta,metas,inputs,dimension);
for block = {'Random','Experiment'}
    key = block{1};
    if ~all(cellfun(@(m) isfield(m,key) && isstruct(m.(key)) && isscalar(m.(key)), metas)), continue; end
    values = cellfun(@(m) m.(key), metas, 'UniformOutput', false);
    meta.(key) = commonFields(values);
    if strcmp(key,'Random')
        meta.Random = mergeSeeds(meta.Random,values,inputs,dimension);
    elseif dimension ~= 3
        meta.(key) = concatenateAxis(meta.(key), values, axis, inputs, dimension);
    end
end
data.Meta = meta;
end

function leaf = retainSourceFields(leaf, source, axes, id, extra, descriptors)
% Previously shared fields may cease to be common on a later merge. Save
% only this source's portion at its original coordinates, even after splits.
names = setdiff(fieldnames(extra),fieldnames(leaf.Fields));
descriptors = setdiff(descriptors,fieldnames(leaf));
if isempty(names) && isempty(descriptors), return; end
shape = resultShape(source);
records = find(source.Meta.SourceIndex == id);
[current{1:3}] = ind2sub(shape,records);
local = cellfun(@(a)a(records),axes,'UniformOutput',false);
for key = reshape(descriptors,1,[])
    axis = 1 + strcmp(key{1},'Algorithms');
    items = source.(key{1});
    saved = items([]);
    saved(local{axis}) = items(current{axis});
    leaf.(key{1}) = saved;
end
keys = recordFields(extra,shape);
for key = names.'
    name = key{1};
    value = extra.(name);
    if ismember(name,keys)
        idx = sub2ind(leaf.Shape,local{:});
        values = reshape(value,prod(shape),[]);
        saved = zeros(prod(leaf.Shape),size(values,2),'like',value);
        saved(idx,:) = values(records,:);
        value = reshape(saved,[leaf.Shape,size(values,2)]);
    elseif strcmp(name,'Seeds') && isnumeric(value) && isvector(value) && numel(value)==shape(3)
        saved = zeros(1,leaf.Shape(3),'like',value);
        saved(local{3}) = value(current{3});
        if ~isrow(value), saved = saved.'; end
        value = saved;
    end
    leaf.Fields.(name) = value;
end
end

function leaf = withoutHandles(leaf)
if isfield(leaf,'Problems') && isstruct(leaf.Problems) && isfield(leaf.Problems,'Fnc')
    leaf.Problems = rmfield(leaf.Problems,'Fnc');
end
end

function shared = commonFields(parts, skip)
if nargin < 2, skip = {}; end
shared = struct();
for key = reshape(setdiff(fieldnames(parts{1}), skip, 'stable'),1,[])
    name = key{1};
    value = parts{1}.(name);
    if all(cellfun(@(x) isfield(x, name) && isequaln(x.(name), value), parts(2:end)))
        shared.(name) = value;
    end
end
end

function merged = concatenateAxis(merged, parts, name, inputs, dimension)
% Missing settings stay in Sources. Never borrow another run's seed.
if isfield(merged, name), merged = rmfield(merged, name); end
if ~all(cellfun(@(p,d) isfield(p,name) && isvector(p.(name)) && ...
        numel(p.(name)) == size(d.Results,dimension), parts, inputs)), return; end
values = cellfun(@(p) reshape(p.(name),1,[]), parts, 'UniformOutput', false);
first = values{1};
if ~all(cellfun(@(x) strcmp(class(x),class(first)), values)), return; end
if isstruct(first) && ~all(cellfun(@(x) isequal(sort(fieldnames(first)),sort(fieldnames(x))), values)), return; end
merged.(name) = [values{:}];
end

function merged = mergeSeeds(merged,parts,inputs,dimension)
% Preserve the usual vector format. Record grids follow all three axes.
if ~all(cellfun(@(p)isfield(p,'Seeds') && isnumeric(p.Seeds),parts)), return; end
values = cellfun(@(p)p.Seeds,parts,'UniformOutput',false);
if all(cellfun(@(v,d)isvector(v) && numel(v)==d.Reps,values,inputs))
    if dimension == 3
        merged = concatenateAxis(merged,parts,'Seeds',inputs,dimension);
    end
    return;
end
if isfield(merged,'Seeds'), merged = rmfield(merged,'Seeds'); end
if all(cellfun(@(v,d)isequal(size(v),size(d.Results)) && ...
        strcmp(class(v),class(values{1})),values,inputs))
    merged.Seeds = cat(dimension,values{:});
end
end

function shape = resultShape(data)
shape = [numel(data.Problems), numel(data.Algorithms), double(data.Reps)];
end

function keys = recordFields(fields, shape)
% Only known extensions whose leading axes match this archive's results.
keys = intersect({'Seeds','StopFE','ObservationChecked','CheckpointFE'},fieldnames(fields));
for k = numel(keys):-1:1
    value = fields.(keys{k});
    if ~(isnumeric(value) || islogical(value)) || ...
            ~isequal([size(value,1),size(value,2),size(value,3)],shape) || ...
            ndims(value) > 3 + strcmp(keys{k},'CheckpointFE')
        keys(k) = [];
    end
end
end

function fields = selectRecords(fields, shape, slice)
if ~isstruct(fields) || ~isscalar(fields), return; end
keys = recordFields(fields, shape);
for i = 1:numel(keys)
    key = keys{i};
    fields.(key) = fields.(key)(slice{:},:);
end
% Earlier runners also saved one seed per repetition as a row/column.
if ~ismember('Seeds',keys) && isfield(fields,'Seeds') && isnumeric(fields.Seeds) && ...
        isvector(fields.Seeds) && numel(fields.Seeds) == shape(3) && isnumeric(slice{3})
    fields.Seeds = fields.Seeds(slice{3});
end
end

function fields = sampleCheckpoints(fields, shape, count)
if isfield(fields,'CheckpointFE') && ismember('CheckpointFE',recordFields(fields,shape))
    fields.CheckpointFE = SampleDataHistory(fields.CheckpointFE,4,count);
end
end

function [data, fields] = mergeRecordFields(data, fields, inputs, dimension)
if ~isfield(fields{1},'Seeds') && ~isfield(fields{1},'CheckpointFE') && ...
        ~isfield(fields{1},'StopFE') && ~isfield(fields{1},'ObservationChecked'), return; end
keys = cellfun(@(f,d) recordFields(f,resultShape(d)),fields,inputs,'UniformOutput',false);
for name = {'Seeds','StopFE','ObservationChecked','CheckpointFE'}
    key = name{1};
    if ~all(cellfun(@(f) isfield(f,key), fields)), continue; end
    values = cellfun(@(f) f.(key),fields,'UniformOutput',false);
    if ~all(cellfun(@(v) strcmp(class(v),class(values{1})),values)), continue; end
    if all(cellfun(@(list) ismember(key,list),keys)) && ...
            all(cellfun(@(v) size(v,4) == size(values{1},4), values))
        data.(key) = cat(dimension,values{:});
    elseif strcmp(key,'Seeds') && dimension == 3 && ...
            all(cellfun(@(v,d) isnumeric(v) && isvector(v) && numel(v)==d.Reps,values,inputs))
        parts = cellfun(@(v) v(:).',values,'UniformOutput',false);
        data.Seeds = [parts{:}];
        if ~isrow(values{1}), data.Seeds = data.Seeds.'; end
    else
        continue;
    end
    for j = 1:numel(fields), fields{j} = rmfield(fields{j},key); end
end
end
