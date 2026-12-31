function [digests, cache] = experimentSourceDigests(names, cache, owner)
%EXPERIMENTSOURCEDIGESTS Resolve shared dependencies once per snapshot.
% A parameter provider can change MATLAB's path or current folder. Discard
% cached resolutions in that case. Never persist them across experiments.
if isempty(cache) || ~strcmp(cache.Folder,pwd) || ~strcmp(cache.Path,path)
    cache = struct('Folder',pwd,'Path',path,'Values',struct());
end
digests = struct();
% which(name) cannot see a solver's private functions from this directory.
% Keep their hashes local to the owning folder, even if a public function
% or another algorithm uses the same name.
if nargin >= 3 && ~isempty(owner)
    folder = fullfile(fileparts(owner),'private');
    if isfolder(folder)
        if ~isfield(cache,'PrivateFolder') || ~strcmp(cache.PrivateFolder,folder)
            files = dir(fullfile(folder,'*.m'));
            for i = 1:numel(files)
                [~,name] = fileparts(files(i).name);
                if files(i).isdir || ~isvarname(name), continue; end
                digests.(name) = MToPFileDigest(fullfile(folder,files(i).name));
            end
            cache.PrivateFolder = folder;
            cache.PrivateValues = digests;
        else
            digests = cache.PrivateValues;
        end
    end
end
for k = 1:numel(names)
    name = names{k};
    if ~isvarname(name) || isfield(digests,name), continue; end
    if ~isfield(cache.Values,name)
        cache.Values.(name) = MToPFileDigest(which(name));
    end
    digests.(name) = cache.Values.(name);
end
end
