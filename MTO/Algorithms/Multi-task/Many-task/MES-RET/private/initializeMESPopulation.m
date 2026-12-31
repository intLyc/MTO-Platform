function CMA = initializeMESPopulation(algorithm, problem, CMA)
%INITIALIZEMESPOPULATION Evaluate the initial samples and record reward baselines.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

CMA.sigma_ratio = ones(problem.T, 1);
CMA.std_ratio = nan(problem.T, max(problem.D));
CMA.mdec_matrix = nan(problem.T, max(problem.D));
CMA.StopFlag = false(1, problem.T);

for t = 1:problem.T
    CMA.gBest{t} = [];
    CMA = algorithm.SamplingAndTransfer(problem, CMA, t);
    CMA = algorithm.ParameterUpdate(problem, CMA, t);

    % The rounded 20th percentile is below the first index for two samples.
    violations = CMA.sample{t}.CVs;
    [~, order] = sort(violations);
    rank = max(1, round(0.2 * numel(violations)));
    CMA.cv_max{t} = violations(order(rank));
    CMA.gBest{t} = algorithm.Best{t};
    CMA.obj_init{t} = CMA.gBest{t}.Obj;
    CMA.cv_init{t} = CMA.gBest{t}.CV;
end
end
