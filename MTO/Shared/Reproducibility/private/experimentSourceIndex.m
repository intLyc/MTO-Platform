function index = experimentSourceIndex(root)
%EXPERIMENTSOURCEINDEX Index installed MATLAB names once per experiment.
% Preserve path order without adding private folders or retaining stale code.
folders = strsplit(path,pathsep);
modules = {'Algorithms','Problems','Shared',fullfile('Metrics','Utils')};
prefixes = cellfun(@(s) [fullfile(root,s) filesep],modules,'UniformOutput',false);
folders = folders(startsWith(strcat(folders,filesep),prefixes));
groups = cell(size(folders));
for i = 1:numel(folders)
    folder = folders{i};
    if contains([folder(numel(root)+1:end) filesep],[filesep 'private' filesep]), continue; end
    groups{i} = dir([folder filesep '*.m']);
end
files = vertcat(groups{:});
files = files(~[files.isdir]);
names = erase({files.name},'.m');
paths = strcat({files.folder},filesep,{files.name});
valid = cellfun(@isvarname,names) & ~strcmp(names,'Contents');
[names,first] = unique(names(valid),'stable');
paths = paths(valid);
index.Files = cell2struct(paths(first),names,2);
index.Private = struct('Folder',{},'Names',{},'References',{});
index.PrivateSHA256 = struct();
end
