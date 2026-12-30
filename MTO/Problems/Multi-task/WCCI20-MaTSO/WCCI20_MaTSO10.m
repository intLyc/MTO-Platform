classdef WCCI20_MaTSO10 < Problem
% <Many-task> <Single-objective> <None>

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

methods
    function Prob = WCCI20_MaTSO10(varargin)
        Prob = Prob@Problem(varargin);
        Prob.maxFE = 1000 * 50 * Prob.T;
    end

    function Parameter = getParameter(Prob)
        Parameter = {'Task Num', num2str(Prob.T)};
        Parameter = [Prob.getRunParameter(), Parameter];
    end

    function Prob = setParameter(Prob, Parameter)
        setTaskCountParameters(Prob, Parameter, 1000 * 50);
    end

    function setTasks(Prob)
        if isempty(Prob.T)
            Prob.T = Prob.defaultT;
        end
        resetManyTaskBenchmark(Prob, benchmark_WCCI20_MaTSO(10, Prob.T));
    end
end
end
