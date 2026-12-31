function [history, stopFE, seeds, sampled] = ReadRunMetadata(data)
%READRUNMETADATA Read recorded values on the current Results axes.
% Missing counts and seeds stay NaN. This view never changes an archive or
% infers replay settings from legacy fields.
meta = struct();
if isfield(data,'Meta') && isstruct(data.Meta) && isscalar(data.Meta), meta = data.Meta; end
shape = size(data.Results,1:3);
if isfield(meta,'History') && isstruct(meta.History) && isequal(size(meta.History),size(data.Results))
    history = meta.History;
else
    history = repmat(struct('StopFE',[],'CheckpointFE',[]),shape);
end
if nargout == 1 && ~any(isfield(data,{'CheckpointFE','StopFE'})) && ~isfield(meta,'Sources')
    return;
end
stopFE = nan(shape);
seeds = nan(shape);
needSeeds = nargout > 2;
if isfield(history,'StopFE')
    valid = arrayfun(@(h) isCount(h.StopFE),history);
    if any(valid(:)), stopFE(valid) = arrayfun(@(h) double(h.StopFE),history(valid)); end
end
[mapped,axes] = ReadMTODataSourceMap(meta,data);
if mapped
    for id = unique(meta.SourceIndex(:)).'
        leaf = meta.Sources{id};
        dest = find(meta.SourceIndex == id);
        coords = cellfun(@(v) double(v(dest)),axes(:).','UniformOutput',false);
        dims = double(leaf.Shape(:).');
        if any(~isfinite(dims) | dims < 1 | dims ~= fix(dims)), continue; end
        if any(cellfun(@(v,n) any(v < 1 | v > n | v ~= fix(v)),coords,num2cell(dims))), continue; end
        source = struct();
        if isfield(leaf,'Meta'), source = leaf.Meta; end
        readFields(leaf.Fields,source,dims,sub2ind(dims,coords{:}),dest);
    end
end
% Older merges sometimes kept aligned arrays only at the top level.
ids = 1:numel(data.Results);
readFields(data,meta,shape,ids,ids);
if nargout > 3
    % Some files retain the sampling grid without a separate stopping FE.
    sampled = false(shape);
    for name = {'CheckpointFE','TaskCheckpointFE'}
        if isfield(history,name{1})
            sampled = sampled | arrayfun(@(h,r) hasGrid(h.(name{1}),size(r.CV,2)),history,data.Results);
        end
    end
end

    function readFields(fields,settings,dims,from,to)
        if needSeeds
            if isstruct(settings) && isscalar(settings)
                if isfield(settings,'Random'), readSeeds(settings.Random,dims,from,to); end
                readSeeds(settings,dims,from,to);
            end
            readSeeds(fields,dims,from,to);
        end
        if aligned(fields,'StopFE',dims,3)
            values = reshape(double(fields.StopFE(from)),[],1);
            valid = isnan(reshape(stopFE(to),[],1)) & isCountArray(values);
            stopFE(to(valid)) = values(valid);
            for k = reshape(to(valid),1,[]), history(k).StopFE = stopFE(k); end
        end
        if aligned(fields,'CheckpointFE',dims,4)
            values = reshape(fields.CheckpointFE,prod(dims),[]);
            for j = 1:numel(to)
                k = to(j);
                if isfield(history,'CheckpointFE') && ~isempty(history(k).CheckpointFE), continue; end
                if size(values,2) == size(data.Results(k).CV,2)
                    history(k).CheckpointFE = double(values(from(j),:));
                end
            end
        end
    end

    function readSeeds(fields,dims,from,to)
        if ~isstruct(fields) || ~isscalar(fields) || ~isfield(fields,'Seeds'), return; end
        values = fields.Seeds;
        if ~isnumeric(values) || ~isreal(values), return; end
        if isvector(values) && numel(values) == dims(3)
            [~,~,from] = ind2sub(dims,from);
        elseif ~aligned(fields,'Seeds',dims,3)
            return;
        end
        values = reshape(double(values(from)),[],1);
        valid = isnan(reshape(seeds(to),[],1)) & isCountArray(values) & values <= 2^32-1;
        seeds(to(valid)) = values(valid);
    end
end

function yes = hasGrid(x,count)
yes = isnumeric(x) && isreal(x) && ~isempty(x) && ismatrix(x) && ...
    (size(x,2) == count || (isvector(x) && numel(x) == count)) && ...
    all(isfinite(x) & x >= 0,'all');
end

function yes = aligned(fields,key,dims,rank)
yes = isfield(fields,key) && isnumeric(fields.(key)) && isreal(fields.(key)) && ...
    ndims(fields.(key)) <= rank && isequal(size(fields.(key),1:3),dims);
end

function yes = isCount(value)
yes = isnumeric(value) && isreal(value) && isscalar(value) && isCountArray(value);
end

function yes = isCountArray(value)
yes = isfinite(value) & value >= 0 & value == fix(value);
end
