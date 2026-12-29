function [figs, files] = mto_render(draw, rows, options, keep)
% Check every destination before creating figures or evaluating a task slice.
options.Visible = validatestring(options.Visible, {'on','off'});
validateattributes(options.Overwrite, {'logical','numeric'}, {'scalar','binary'});
paths = options.Save;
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
        files{(i-1)*numel(rows)+j} = mto_output_path(fullfile(folder, [filename, ext]), options.Overwrite);
    end
end
if numel(unique(files)) ~= numel(files)
    error('MToP:FigurePath', 'Duplicate figure destination.');
end
figs = draw(options);
try
    for i = 1:numel(files)
        fig = figs(mod(i-1, numel(figs)) + 1);
        [~, ~, ext] = fileparts(files{i});
        if strcmpi(ext, '.fig')
            savefig(fig, files{i});
        else
            exportgraphics(fig, files{i}, 'Resolution', 300);
        end
    end
catch ME
    delete(figs(isgraphics(figs)));
    rethrow(ME);
end
if ~keep && strcmp(options.Visible, 'off'), delete(figs); end
end
