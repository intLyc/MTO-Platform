function [sample, rank] = evaluateAndRankMESSamples(algorithm, sample, problem, task, cvMax)
%EVALUATEANDRANKMESSAMPLES Apply the MES-RET epsilon and boundary penalties.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

sample = algorithm.Evaluation(sample, problem, task);

% Relax violations only for ranking, leaving evaluated individuals intact.
cv = sample.CVs;
if algorithm.FE < 0.3 * problem.maxFE && cvMax > 0
    epsilon = cvMax * ((1 - algorithm.FE / (0.3 * problem.maxFE))^8);
    cv(cv < epsilon) = 0;
end

% A remaining violation puts the boundary penalty on CV. Otherwise the
% penalty applies to the objective, preserving the original tie breaking.
if ~problem.Bounded
    scores = [cv, sample.Objs];
elseif any(cv > 0)
    penalty = boundaryPenalty(sample, max(cv));
    scores = [cv + penalty, sample.Objs];
else
    penalty = boundaryPenalty(sample, max(abs(sample.Objs)));
    scores = [cv, sample.Objs + penalty];
end
[~, rank] = sortrows(scores, [1, 2]);
end

function penalty = boundaryPenalty(sample, scale)
if scale < 1, scale = 1; end
penalty = zeros(length(sample), 1);
for i = 1:length(sample)
    penalty(i) = BoundaryViolation(sample(i).Dec) * scale;
end
end
