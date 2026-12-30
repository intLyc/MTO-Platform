function evaluate = preparePooledHV(data, problem, tasks, ~)
% Normalize HV using bounds of the pooled final feasible nondominated front.
reference = CollectFinalMetricFront(data, problem, tasks);
if isempty(reference)
    objectives = size(data.Results(problem, 1, 1).Obj{tasks(1)}, 3);
    upper = ones(1, objectives);
    lower = zeros(1, objectives);
else
    upper = max(reference, [], 1);
    lower = min(reference, [], 1);
end
evaluate = @(front) getHV(front, upper, lower);
end
