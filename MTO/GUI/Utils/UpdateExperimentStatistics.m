function UpdateExperimentStatistics(app)
%UPDATEEXPERIMENTSTATISTICS Show test results and report new Friedman tests.
if strcmp(app.EDataTypeDropDown.Value, 'Reps') || isempty(app.EData), return; end
raw = app.EResultTableData;
app.ETableTest = {};
app.EUITable.Data = app.ETableView;
labels = app.EUITable.RowName;
app.EUITable.RowName = labels(1:size(raw, 1));
[result, view, extra, testData] = ExperimentStatistics(raw, app.EMetricMin, ...
    app.ETableData, app.ETestTypeDropDown.Value, app.EAlgorithmDropDown.Value, app.ETableView);
if isfield(result, 'OverallP')
    % The overall test does not depend on the base algorithm or display format.
    kind = result.Mode;
    key = struct('Data', raw, 'Mode', kind, 'Minimize', app.EMetricMin, ...
        'Metric', app.EDataTypeDropDown.Value, 'Algorithms', {app.EUITable.ColumnName});
    previous = getappdata(app.EUITable, 'MTOFriedmanPrinted');
    if ~isequaln(previous, key)
        if result.Valid
            fprintf('[Friedman %s] overall p=%.6g; N=%d comparison rows; k=%d; reps=%d; NaN failures=%d; NaN=worst.\n', ...
                kind, result.OverallP, result.N, result.K, result.Reps, result.FailedObservations);
            if strcmp(kind, 'mean')
                fprintf('  Mean mode uses omitnan (successful runs only); all-failed cells rank worst; success counts range %d/%d to %d/%d.\n', ...
                    min(result.SuccessCounts, [], 'all'), result.Reps, max(result.SuccessCounts, [], 'all'), result.Reps);
            end
        else
            fprintf('[Friedman %s] not computed: %s\n', kind, result.Reason);
        end
        setappdata(app.EUITable, 'MTOFriedmanPrinted', key);
    end
end
if ~isempty(extra)
    app.ETableTest = testData;
    app.EUITable.RowName = [app.EUITable.RowName(:); extra];
    app.EUITable.Data = view;
end
app.EupdateTableHighlight();
end
