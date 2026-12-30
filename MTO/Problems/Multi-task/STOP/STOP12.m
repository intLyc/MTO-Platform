classdef STOP12 < Problem
% <Many-task> <Single-objective> <None>

%% Original:
%------------------------------- Reference --------------------------------
% @Article{Xue2023STOP-G,
%   title      = {A Scalable Test Problem Generator for Sequential Transfer Optimization},
%   author     = {Xue, Xiaoming and Yang, Cuie and Feng, Liang and Zhang, Kai and Song, Linqi and Tan, Kay Chen},
%   journal    = {IEEE Transactions on Cybernetics},
%   year       = {2025},
%   number     = {5},
%   pages      = {2110-2123},
%   volume     = {55},
%   doi        = {10.1109/TCYB.2025.3547565},
% }
%--------------------------------------------------------------------------
%% Modified by:
%------------------------------- Reference --------------------------------
% @Article{Zhang2025DTSKT,
%   title      = {Distribution Direction-Assisted Two-Stage Knowledge Transfer for Many-Task Optimization},
%   author     = {Zhang, Tingyu and Wu, Xinyi and Li, Yanchi and Gong, Wenyin and Qin, Hu},
%   journal    = {IEEE Transactions on Systems, Man, and Cybernetics: Systems},
%   year       = {2025},
%   pages      = {1-15},
%   doi        = {10.1109/TSMC.2025.3598800},
% }
%--------------------------------------------------------------------------

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------
methods
    function Prob = STOP12(varargin)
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
        tasks = benchmark_STOP(12, Prob.T);
        Prob.D = [tasks.Dim];
        Prob.Fnc = {tasks.Fnc};
        Prob.Lb = {tasks.Lb};
        Prob.Ub = {tasks.Ub};
    end
end
end
