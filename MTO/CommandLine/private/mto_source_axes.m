function local = mto_source_axes(map, axes, idx)
% Map a rectangular block to its original problem, algorithm and seed indices.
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
end
end
