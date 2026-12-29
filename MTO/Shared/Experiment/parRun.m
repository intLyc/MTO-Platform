function [result, history] = parRun(Algo, Prob, se)
if se ~= -1
    rng(se, 'threefry');
end
Prob.setTasks();
Algo.reset();
Algo.run(Prob);
if nargout > 1
    [result, history] = GetExperimentResult(Algo, Prob);
else
    result = Algo.getResult(Prob);
end
end
