function setTaskCountParameters(problem, values, evaluationsPerTask)
%SETTASKCOUNTPARAMETERS Keep an explicit budget until the task count changes.
taskCount = str2double(values{3});
if problem.T == taskCount
    problem.setRunParameter(values(1:2));
else
    problem.T = taskCount;
    problem.maxFE = evaluationsPerTask * problem.T;
    problem.setRunParameter({values{1}, num2str(problem.maxFE)});
end
end
