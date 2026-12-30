classdef (Abstract) HVPointProblem < Problem
%HVPOINTPROBLEM A fixed hypervolume point per task, no reference front.
% Subclasses supply only getRefPoint. The 1.x accessor returns the same cells.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

methods (Abstract)
    points = getRefPoint(Prob)
end

methods
    function Prob = HVPointProblem(varargin)
        Prob@Problem(varargin{:});
    end

    function optimum = getOptimum(Prob)
        optimum = Prob.getRefPoint();
    end
end
end
