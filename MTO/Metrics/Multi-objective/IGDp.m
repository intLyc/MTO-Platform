function result = IGDp(MTOData, varargin)
% <Single-task/Multi-task/Many-task> <Multi-objective> <None/Constrained>
% MToP {"Reference":"front","Calculator":"getIGDp"}

% Inverted Generational Distance Plus (IGD+)

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

result = CreateMetricResult(MTOData, 'Min', false, true);
result = ComputeParetoMetric(MTOData, result, false, @prepare, mfilename, varargin{:});
end

function evaluate = prepare(~, ~, ~, reference)
% Use the task optimum (pooled nondominated optima for CMT).
% IGD+: mean nearest distance using max(front - referencePoint, 0).
evaluate = @(front) getIGDp(front, reference);
end
