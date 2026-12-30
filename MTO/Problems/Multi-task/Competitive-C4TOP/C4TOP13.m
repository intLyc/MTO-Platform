classdef C4TOP13 < Problem
% <Multi-task> <Single-objective> <Competitive>

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

methods
    function Prob = C4TOP13(varargin)
        Prob = Prob@Problem(varargin);
        Prob.maxFE = 500 * 100 * 4;
    end

    function setTasks(Prob)
        assignBenchmarkTasks(Prob, benchmark_C4TOP(13));
    end
end
end
