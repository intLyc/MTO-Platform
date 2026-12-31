function reward = computeMESFitnessReward(numTasks, CMA)
%COMPUTEMESFITNESSREWARD Softmax rewards for relative improvement on active tasks.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

active = ~CMA.StopFlag;
if ~any(active)
    reward = ones(1, numTasks) / numTasks;
    return;
end

improvement = zeros(1, numTasks);
for t = 1:numTasks
    if ~active(t), continue; end
    % A feasible best is scored by objective, an infeasible best by CV.
    if CMA.gBest{t}.CV <= 0
        previous = CMA.PreviousPara{t}.fitness(2);
        initial = CMA.obj_init{t};
        current = CMA.gBest{t}.Obj;
    else
        previous = CMA.PreviousPara{t}.fitness(1);
        initial = CMA.cv_init{t};
        current = CMA.gBest{t}.CV;
    end
    improvement(t) = max(0, previous - current) / (abs(initial - previous) + 1e-12);
end

values = improvement(active);
lower = min(values);
span = max(values) - lower;
if span < 1e-9
    normalized = zeros(size(values));
else
    normalized = (values - lower) / span;
end
weights = exp(normalized);
reward = zeros(1, numTasks);
reward(active) = weights / sum(weights);
if any(isnan(reward))
    reward = ones(1, numTasks) / numTasks;
end
end
