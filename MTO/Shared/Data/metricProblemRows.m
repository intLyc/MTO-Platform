function rows = metricProblemRows(problems, rowCount, indices)
%METRICPROBLEMROWS Select problem-level or per-task rows in the supplied order.
if rowCount == numel(problems)
    rows = indices;
else
    edges = [0, cumsum([problems.T])];
    ranges = arrayfun(@(p) edges(p)+1:edges(p+1), indices, 'UniformOutput', false);
    rows = [ranges{:}];
end
end
