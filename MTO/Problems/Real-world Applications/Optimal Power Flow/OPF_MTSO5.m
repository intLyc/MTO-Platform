classdef OPF_MTSO5 < Problem
% <Multi-task> <Single-objective> <Constrained>

% Optimal Power Flow as Constrained Multitask Optimization

%------------------------------- Reference --------------------------------
% @Article{Li2023MTES-KG,
%   title    = {Multitask Evolution Strategy with Knowledge-Guided External Sampling},
%   author   = {Li, Yanchi and Gong, Wenyin and Li, Shuijia},
%   journal  = {IEEE Transactions on Evolutionary Computation},
%   year     = {2023},
%   doi      = {10.1109/TEVC.2023.3330265},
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
    function Prob = OPF_MTSO5(varargin)
        Prob = Prob@Problem(varargin{:});
        Prob.maxFE = 1000 * 200;
    end

    function setTasks(Prob)
        Prob.T = 2;
        Prob.D(1) = 24;
        Prob.Fnc{1} = @(x)IEEE_30_SO(x, 5);
        Prob.Lb{1} = [20 15 10 10 12 0.95 0.95 0.95 0.95 0.95 0.95 0 0 0 0 0 0 0 0 0 0.9 0.9 0.9 0.9];
        Prob.Ub{1} = [80 50 35 30 40 1.1 1.1 1.1 1.1 1.1 1.1 5 5 5 5 5 5 5 5 5 1.1 1.1 1.1 1.1];
        Prob.D(2) = 33;
        Prob.Fnc{2} = @(x)IEEE_57_SO(x, 5);
        Prob.Lb{2} = [30 40 30 100 30 100 0.95 * ones(1, 7) 0 0 0 0.9 * ones(1, 17)];
        Prob.Ub{2} = [100 140 100 550 100 410 1.1 * ones(1, 7) 20 20 20 1.1 * ones(1, 17)];
    end
end
end
