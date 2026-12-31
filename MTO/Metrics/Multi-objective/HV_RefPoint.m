function result = HV_RefPoint(MTOData, varargin)
% <Single-task/Multi-task/Many-task> <Multi-objective> <None/Constrained>
% MToP {"Reference":"point","Calculator":"getHV","SampleFrom":5}

% Hypervolume in the original objective units against a fixed HV point.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

result = CreateMetricResult(MTOData, 'Max', false, true);
result = ComputeParetoMetric(MTOData, result, false, @prepare, mfilename, varargin{:});
end

function evaluate = prepare(~, ~, ~, reference)
% The resolver supplies one point in the original objective units.
evaluate = @(front) getHV(front, reference);
end
