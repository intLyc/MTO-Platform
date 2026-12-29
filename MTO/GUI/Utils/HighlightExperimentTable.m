function HighlightExperimentTable(app)
%HIGHLIGHTEXPERIMENTTABLE Apply Experiment table colors in original priority order.
app.EUITable.removeStyle();
if strcmp(app.EDataTypeDropDown.Value, 'Reps')
    app.EHighlightMatrix = zeros(size(app.EUITable.DisplayData));
else
    [best, worst] = ExperimentTableHighlights(app.ETableData, app.EUITable.Data, ...
        app.EMetricMin, app.EHighlightTypeDropDown.Value);
    app.EHighlightMatrix = best;
    if any(worst, 'all')
        [col, row] = find(worst.');
        app.EUITable.addStyle(uistyle('BackgroundColor', [1.00, 0.60, 0.60]), 'cell', [row, col]);
    end
    if any(best, 'all')
        [col, row] = find(best.');
        app.EUITable.addStyle(uistyle('BackgroundColor', [0.67, 0.95, 0.67]), 'cell', [row, col]);
        app.EUITable.addStyle(uistyle('FontWeight', 'bold'), 'cell', [row, col]);
    end
end
drawnow;
end
