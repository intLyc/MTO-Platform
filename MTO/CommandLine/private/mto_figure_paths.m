function files = mto_figure_paths(paths, rows, overwrite)
% Resolve the same split filenames for report planning and rendering.
if isempty(paths), paths = {}; end
if ischar(paths) || isstring(paths), paths = cellstr(paths); end
if ~iscellstr(paths)
    error('MToP:FigurePath', 'Save accepts a filename or a list of filenames.');
end
paths = paths(~cellfun(@isempty, paths));
files = cell(1, numel(paths) * numel(rows));
for i = 1:numel(paths)
    [folder, name, ext] = fileparts(paths{i});
    if ~ismember(lower(ext), {'.png','.pdf','.fig','.eps'})
        error('MToP:FigureFormat', 'Specify a PNG, PDF, FIG or EPS file.');
    end
    for j = 1:numel(rows)
        filename = name;
        if numel(rows) > 1, filename = sprintf('%s-row%d', name, rows(j)); end
        files{(i-1)*numel(rows)+j} = mto_output_path(fullfile(folder, [filename, ext]), overwrite);
    end
end
if numel(unique(files)) ~= numel(files)
    error('MToP:FigurePath', 'Duplicate figure destination.');
end
end
