function [digests, cache] = experimentSourceDigests(names, cache)
%EXPERIMENTSOURCEDIGESTS Resolve shared dependencies once per snapshot.
% A parameter provider can change MATLAB's path or current folder. Discard
% cached resolutions in that case. Never persist them across experiments.
if isempty(cache) || ~strcmp(cache.Folder,pwd) || ~strcmp(cache.Path,path)
    cache = struct('Folder',pwd,'Path',path,'Values',struct());
end
digests = struct();
for k = 1:numel(names)
    name = names{k};
    if ~isvarname(name), continue; end
    if ~isfield(cache.Values,name)
        cache.Values.(name) = MToPFileDigest(which(name));
    end
    digests.(name) = cache.Values.(name);
end
end
