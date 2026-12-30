classdef CEC17_MTSO1_CI_HS < Problem
% <Multi-task> <Single-objective> <None>

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

methods
    function Prob = CEC17_MTSO1_CI_HS(varargin)
        Prob = Prob@Problem(varargin);
        Prob.maxFE = 1000 * 100;
    end

    function setTasks(Prob)
        assignBenchmarkTasks(Prob, benchmark_CEC17_MTSO(1));
    end
end
end
