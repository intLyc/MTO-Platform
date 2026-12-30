classdef CEC20_RWCO40 < Problem
% <Single-task> <Single-objective> <Constrained>

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

methods
    function Prob = CEC20_RWCO40(varargin)
        Prob = Prob@Problem(varargin);
        Prob.maxFE = eva_CEC20_RWCO(40);
    end

    function setTasks(Prob)
        assignBenchmarkTasks(Prob, benchmark_CEC20_RWCO(40));
    end
end
end
