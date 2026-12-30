function resetManyTaskBenchmark(problem, tasks, objectives)
%RESETMANYTASKBENCHMARK Replace a variable-size task set, including shrinkage.
% Single-objective suites leave the scalar M from Problem unchanged.
if nargin > 2
    problem.M = [];
end
problem.D = [];
problem.Fnc = {};
problem.Lb = {};
problem.Ub = {};
for t = 1:problem.T
    if nargin > 2
        problem.M(t) = objectives;
    end
    problem.D(t) = tasks(t).Dim;
    problem.Fnc{t} = tasks(t).Fnc;
    problem.Lb{t} = tasks(t).Lb;
    problem.Ub{t} = tasks(t).Ub;
end
end
