function [result, history] = parRun(Algo, Prob, se)
%PARRUN Run one GUI or command-line repetition. A seed of -1 keeps the
% caller's RNG state as the starting point. Request history only for Meta.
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
