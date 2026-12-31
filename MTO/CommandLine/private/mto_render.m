function [figs, files] = mto_render(draw, rows, options, keep)
% Check every destination before creating figures or evaluating a task slice.
options.Visible = validatestring(options.Visible, {'on','off'});
validateattributes(options.Overwrite, {'logical','numeric'}, {'scalar','binary'});
files = mto_figure_paths(options.Save,rows,options.Overwrite);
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
