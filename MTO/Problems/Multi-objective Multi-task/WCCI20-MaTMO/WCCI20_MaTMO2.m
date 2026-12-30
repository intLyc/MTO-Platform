classdef WCCI20_MaTMO2 < Problem
% <Many-task> <Multi-objective> <None>

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

methods
    function Prob = WCCI20_MaTMO2(varargin)
        Prob = Prob@Problem(varargin);
        Prob.maxFE = 500 * 100 * Prob.T;
    end

    function Parameter = getParameter(Prob)
        Parameter = {'Task Num', num2str(Prob.T)};
        Parameter = [Prob.getRunParameter(), Parameter];
    end

    function Prob = setParameter(Prob, Parameter)
        setTaskCountParameters(Prob, Parameter, 500 * 100);
    end

    function setTasks(Prob)
        if isempty(Prob.T)
            Prob.T = Prob.defaultT;
        end
        resetManyTaskBenchmark(Prob, benchmark_WCCI20_MaTMO(2, Prob.T), 2);
    end

    function optimum = getOptimum(Prob)
        N = 10000; M = 2;
        for t = 1:Prob.T
            % circle
            optimum{t} = generateUniformPoints(N, M);
            optimum{t} = optimum{t} ./ repmat(sqrt(sum(optimum{t}.^2, 2)), 1, M);
        end
    end
end
end
