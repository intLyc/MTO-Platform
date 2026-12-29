function figs = PlotExperimentRows(result, options, kind, drawRow)
% Shared window layout for the Experiment module and mto_plot.
% The GUI supplies its selected table cells. The command line supplies the
% same row/column pairs together with a metric result and display options.

curves = strcmp(kind, 'Convergence');
if isempty(options)
    app = result;
    options = struct();
    if curves
        values = app.EResultConvergeData;
        msg = 'Select calculated metric data from table first!';
    else
        values = app.EResultParetoData;
        msg = 'Select calculated multi-objective metric data from table first!';
    end
    if strcmp(app.EDataTypeDropDown.Value, 'Reps') || isempty(values) || isempty(app.ETableSelected)
        figs = gobjects(0);
        uiconfirm(app.MToPUIFigure, msg, 'warning', 'Icon', 'warning');
        return;
    end
    result = struct();
    result.Name = app.EDataTypeDropDown.Value;
    result.RowName = app.EUITable.RowName;
    result.ColumnName = app.EUITable.ColumnName;
    if curves
        result.ConvergeData = values;
        options.Mode = app.EConvergeTypeDropDown.Value;
    else
        result.ParetoData = values;
        result.TableData = app.EResultTableData;
    end
    options.Cells = app.ETableSelected;
    options.Split = app.ESplitCheckBox.Value;
    options.Visible = get(groot, 'DefaultFigureVisible');
end

style = PlotStyle();
rows = unique(options.Cells(:, 1));
split = options.Split || isscalar(rows);
if curves
    yLabel = strrep(result.Name, '_', ' ');
    if strcmp(options.Mode, 'Log Type2'), yLabel = ['Log - ', yLabel]; end
    tileSize = [320, 260];
else
    tileSize = [300, 300];
end
figs = gobjects(1, 0);
try
    if split
        position = [10, 50, 340, 300];
    else
        [nr, nc] = PlotGridSize(numel(rows));
        figs(1) = figure('Position', PlotFigurePosition(nr, nc, tileSize), 'Visible', options.Visible);
        layout = tiledlayout(figs(1), nr, nc, 'TileSpacing', 'compact', 'Padding', 'compact');
    end
    for i = 1:numel(rows)
        if split
            figs(i) = figure('Position', position, 'Visible', options.Visible);
            if position(1) < 1600
                position(1) = position(1) + position(3);
            else
                position(1:2) = [10, position(2) + position(4) + 80];
            end
            ax = axes(figs(i));
        else
            ax = nexttile(layout);
        end
        row = rows(i);
        algorithms = options.Cells(options.Cells(:, 1) == row, 2);
        [handles, labels, aspect] = drawRow(ax, result, row, algorithms, options, style);
        if split
            if curves
                set(ax, 'OuterPosition', [0, 0, 1, 1]);
                ylabel(ax, yLabel);
                xlabel(ax, 'Evaluation');
            end
            legend(ax, handles, labels, 'Location', 'best');
        elseif i == 1
            % A combined figure uses the first selected row's legend.
            sharedHandles = handles;
            sharedLabels = labels;
        end
        title(ax, strrep(result.RowName(row), '_', '\_'), 'FontWeight', style.TitleFontWeight);
        grid(ax, 'on');
        if split && ~curves, set(ax, 'OuterPosition', [0, 0, 1, 1]); end
        PlotStyle(ax);
        set(ax, 'LooseInset', get(ax, 'TightInset') + 0.02);
        pbaspect(ax, aspect);
    end
    if ~split
        if curves
            font = {'FontWeight', style.FontWeight, 'FontName', style.FontName, 'FontSize', style.SharedLabelFontSize};
            xlabel(layout, 'Evaluation', font{:});
            ylabel(layout, yLabel, font{:});
        end
        lgd = legend(ax, sharedHandles, sharedLabels, 'Orientation', 'horizontal', ...
            'FontName', style.FontName, 'FontSize', style.SharedLegendFontSize);
        lgd.Layout.Tile = 'south';
    end
catch ME
    delete(figs(isgraphics(figs)));
    rethrow(ME);
end
end
