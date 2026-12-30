function setDimensionParameters(problem, values, dimension, defaultBudget)
%SETDIMENSIONPARAMETERS Apply a single-task benchmark's dimension policy.
% A change of dimension resets the budget. When the normalized dimension
% stays the same, pass the original population and budget text through.
if problem.D == dimension
    problem.setRunParameter(values(1:2));
else
    problem.D = dimension;
    problem.maxFE = defaultBudget;
    problem.setRunParameter({values{1}, num2str(problem.maxFE)});
end
end
