function ready = PrepareExperimentPlot(app, kind)
%PREPAREEXPERIMENTPLOT Rebuild missing display fields without editing EData.
ready = false;
name = app.EDataTypeDropDown.Value;
if strcmp(name,'Reps') || isempty(app.EData) || isempty(app.EResultTableData)
    uialert(app.MToPUIFigure,'Select a calculated metric first.','No metric','Icon','warning');
    return;
end
result.Name = name;
result.TableData = app.EResultTableData;
result.RowName = app.EUITable.RowName(1:size(result.TableData,1));
result.ColumnName = app.EUITable.ColumnName;
if app.EMetricMin, result.Metric = 'Min'; else, result.Metric = 'Max'; end
result.ConvergeData = app.EResultConvergeData;
result.ParetoData = app.EResultParetoData;
[result,reason] = CompleteMetricPlots(app.EData,result,kind, ...
    app.EDataTypeDropDown.UserData,app.EParallelCheckBox.Value);
if ~isempty(reason)
    uialert(app.MToPUIFigure,reason,'Plot unavailable','Icon','warning');
    return;
end
app.EResultConvergeData = result.ConvergeData;
app.EResultParetoData = result.ParetoData;
ready = true;
end
