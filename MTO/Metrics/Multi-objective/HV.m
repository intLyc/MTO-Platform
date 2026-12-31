function result = HV(MTOData, varargin)
% <Single-task/Multi-task/Many-task> <Multi-objective> <None/Constrained>
% MToP {"Reference":"pooled","Calculator":"getHV","Normalization":"preparePooledHV","SampleFrom":5}

% Hypervolume (HV)

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

result = CreateMetricResult(MTOData, 'Max', true, true);
result = ComputeParetoMetric(MTOData, result, false, @preparePooledHV, mfilename, varargin{:});
end
