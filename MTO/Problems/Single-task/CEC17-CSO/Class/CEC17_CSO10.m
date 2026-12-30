classdef CEC17_CSO10 < Problem
% <Single-task> <Single-objective> <Constrained>

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

methods
    function Prob = CEC17_CSO10(varargin)
        Prob = Prob@Problem(varargin);
        Prob.maxFE = 20000 * Prob.D;
    end

    function Parameter = getParameter(Prob)
        Parameter = {'Dim', num2str(Prob.D)};
        Parameter = [Prob.getRunParameter(), Parameter];
    end

    function Prob = setParameter(Prob, Parameter)
        D = str2double(Parameter{3});
        if D > 100, D = 100; end
        setDimensionParameters(Prob, Parameter, D, 20000 * D);
    end

    function setTasks(Prob)
        if isempty(Prob.D)
            Prob.D = Prob.defaultD;
            if Prob.D > 100, Prob.D = 100; end
        end
        assignBenchmarkTasks(Prob, benchmark_CEC17_CSO(10, Prob.D));
    end
end
end
