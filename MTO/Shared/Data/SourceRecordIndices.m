function local = SourceRecordIndices(map, axes, idx, sourceShape)
%SOURCERECORDINDICES Map a block to the original problem, algorithm and seed indices.
% Return an empty cell for inconsistent grids or out-of-range coordinates.
local = idx;
if isempty(axes), return; end
for k = 1:3
    if isequal(size(axes{k}),size(map))
        part = axes{k}(idx{:});
        pick = {1,1,1}; pick{k} = ':';
        local{k} = reshape(part(pick{:}),1,[]);
        shape = [1,1,1]; shape(k) = numel(local{k});
        if any(part ~= reshape(local{k},shape),'all')
            local = {};
            return;
        end
    else
        local{k} = axes{k}(idx{k});
    end
    v = local{k};
    if any(~isfinite(v) | v < 1 | v > sourceShape(k) | v ~= fix(v),'all')
        local = {};
        return;
    end
end
end
