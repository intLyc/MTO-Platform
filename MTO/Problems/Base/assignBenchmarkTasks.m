function assignBenchmarkTasks(problem, tasks)
%ASSIGNBENCHMARKTASKS Install a fixed set of single-objective task descriptors.
% The benchmark supplies the evaluators. Keep their handles and task order.
problem.T = length(tasks);
if isa(problem,'Problem')
    problem.RequiredMex = {};
    if isfield(tasks,'RequiredMex')
        names = {tasks.RequiredMex};
        problem.RequiredMex = unique(names(~cellfun(@isempty,names)),'stable');
    end
end
for t = 1:problem.T
    problem.D(t) = tasks(t).Dim;
    problem.Fnc{t} = tasks(t).Fnc;
    problem.Lb{t} = tasks(t).Lb;
    problem.Ub{t} = tasks(t).Ub;
end
end
