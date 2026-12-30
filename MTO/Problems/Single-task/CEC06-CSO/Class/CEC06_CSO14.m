classdef CEC06_CSO14 < Problem
% <Single-task> <Single-objective> <Constrained>

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

methods
    function Prob = CEC06_CSO14(varargin)
        Prob = Prob@Problem(varargin);
        Prob.maxFE = 500000;
    end

    function setTasks(Prob)
        assignBenchmarkTasks(Prob, benchmark_CEC06_CSO(14));
    end
end
end
