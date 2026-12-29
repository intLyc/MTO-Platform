function [base, minimize, reps] = mto_table_input(R, selection)
% Validate the metric result without assuming every metric has histories.
if ~IsMetricResult(R)
    error('MToP:MetricResult', 'Expected a single metric result with matching row and column labels.');
end
base = mto_indices(selection, R.ColumnName);
if ~isscalar(base)
    error('MToP:StatisticsBase', 'Choose one reference algorithm by name or column index.');
end
minimize = strcmp(R.Metric, 'Min');
reps = isfield(R, 'Name') && strcmp(R.Name, 'Reps');
end
