classdef jDE < Algorithm
% <Single-task> <Single-objective> <None/Constrained> <Year: 2006>

%------------------------------- Reference --------------------------------
% @Article{Brest2006jDE,
%   title   = {Self-Adapting Control Parameters in Differential Evolution: A Comparative Study on Numerical Benchmark Problems},
%   author  = {Brest, Janez and Greiner, Sao and Boskovic, Borko and Mernik, Marjan and Zumer, Viljem},
%   journal = {IEEE Transactions on Evolutionary Computation},
%   year    = {2006},
%   number  = {6},
%   pages   = {646-657},
%   volume  = {10},
%   doi     = {10.1109/TEVC.2006.872133},
% }
%--------------------------------------------------------------------------

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

properties (SetAccess = public)
    T1 = 0.1
    T2 = 0.1
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'T1: probability of F change', num2str(Algo.T1), ...
                'T2: probability of CR change', num2str(Algo.T2)};
    end

    function Algo = setParameter(Algo, Parameter)
        i = 1;
        Algo.T1 = str2double(Parameter{i}); i = i + 1;
        Algo.T2 = str2double(Parameter{i}); i = i + 1;
    end

    function run(Algo, Prob)
        population = initializePopulations(Algo, Prob, Individual_DE);
        % Initialize F and CR in the same order as the original jDE.
        for t = 1:Prob.T
            for i = 1:length(population{t})
                population{t}(i).F = rand() * 0.9 + 0.1;
                population{t}(i).CR = rand();
            end
        end
        runPairwiseDE(Algo, Prob, population);
    end

    function offspring = Generation(Algo, population)
        for i = 1:length(population)
            offspring(i) = population(i);

            % parameter self-adaptation
            offspring(i).F = population(i).F;
            offspring(i).CR = population(i).CR;
            if rand() < Algo.T1
                offspring(i).F = rand() * 0.9 + 0.1;
            end
            if rand() < Algo.T2
                offspring(i).CR = rand();
            end

            A = randperm(length(population), 4);
            A(A == i) = []; x1 = A(1); x2 = A(2); x3 = A(3);

            offspring(i).Dec = population(x1).Dec + offspring(i).F * (population(x2).Dec - population(x3).Dec);
            offspring(i).Dec = binomialCrossover(offspring(i).Dec, population(i).Dec, offspring(i).CR);

            offspring(i).Dec = clipNormalizedDecisions(offspring(i).Dec);
        end
    end
end
end
