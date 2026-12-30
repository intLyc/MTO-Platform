function assignBenchmarkTasks(problem, tasks)
%ASSIGNBENCHMARKTASKS Install a fixed set of single-objective task descriptors.
% The benchmark supplies the evaluators. Keep their handles and task order.
problem.T = length(tasks);
for t = 1:problem.T
    problem.D(t) = tasks(t).Dim;
    problem.Fnc{t} = tasks(t).Fnc;
    problem.Lb{t} = tasks(t).Lb;
    problem.Ub{t} = tasks(t).Ub;
end
end
