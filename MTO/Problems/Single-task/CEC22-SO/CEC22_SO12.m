classdef CEC22_SO12 < Problem
% <Single-task> <Single-objective> <None>

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

methods
    function Prob = CEC22_SO12(varargin)
        Prob = Prob@Problem(varargin);
        if Prob.D == 10
            Prob.maxFE = 200 * 1000;
        else
            Prob.maxFE = 1000 * 1000;
        end
    end

    function Parameter = getParameter(Prob)
        Parameter = {'Dim', num2str(Prob.D)};
        Parameter = [Prob.getRunParameter(), Parameter];
    end

    function Prob = setParameter(Prob, Parameter)
        [D, budget] = cec22DimensionSettings(str2double(Parameter{3}));
        setDimensionParameters(Prob, Parameter, D, budget);
    end

    function setTasks(Prob)
        if isempty(Prob.D)
            Prob.D = cec22DimensionSettings(Prob.defaultD);
        end
        assignBenchmarkTasks(Prob, benchmark_CEC22_SO(12, Prob.D));
    end
end
end
