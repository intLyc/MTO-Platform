function [names, years, entries] = ReadPlatformCatalog(root, required, excluded, singleFile)
% Scan the same second-line labels for the GUI and the command line.
if nargin < 2
    required = {{'Single-task','Multi-task','Many-task'}, ...
        {'Single-objective','Multi-objective','Many-objective'}};
end
if nargin < 3, excluded = {}; end
names = {};
years = containers.Map('KeyType', 'char', 'ValueType', 'char');
entries = struct('Name', {}, 'DisplayName', {}, 'Year', {}, 'Labels', {}, 'File', {});
if nargin < 4
    folders = split(genpath(root), pathsep);
    pattern = '*.m';
else
    % Direct calls use the same labels without scanning unrelated suites.
    [folder, name, ext] = fileparts(singleFile);
    if ~startsWith(folder,[root filesep]) && ~strcmp(folder,root), return; end
    folders = {folder};
    pattern = [name ext];
end
for i = 1:numel(folders)
    if isempty(folders{i}), continue; end
    files = dir(fullfile(folders{i}, pattern));
    for j = 1:numel(files)
        file = fullfile(files(j).folder, files(j).name);
        fid = fopen(file, 'r');
        if fid < 0, continue; end
        cleanup = onCleanup(@() fclose(fid));
        fgetl(fid); header = fgetl(fid); clear cleanup;
        if ~MatchCatalogLabels(header, required, excluded), continue; end
        name = files(j).name(1:end-2);
        names{end+1} = name;
        if nargout > 1
            token = regexp(header, '<Year:\s*((?:19|20)\d{2})>', 'tokens', 'once');
            if isempty(token), years(name) = ''; else, years(name) = token{1}; end
        end
        if nargout > 2
            labels = regexp(header, '(?<=<)[^<>]*(?=>)', 'match');
            entries(end+1) = struct('Name', name, 'DisplayName', strrep(name, '_', '-'), ...
                'Year', str2double(years(name)), 'Labels', {labels}, 'File', file);
        end
    end
end
names = unique(names, 'stable');
end
