classdef DE < Algorithm
% <Single-task> <Single-objective> <None/Constrained> <Year: Unknown>

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

properties (SetAccess = public)
    F = 0.5
    CR = 0.9
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'F: Mutation Factor', num2str(Algo.F), ...
                'CR: Crossover Rate', num2str(Algo.CR)};
    end

    function Algo = setParameter(Algo, Parameter)
        i = 1;
        Algo.F = str2double(Parameter{i}); i = i + 1;
        Algo.CR = str2double(Parameter{i}); i = i + 1;
    end

    function validateRun(~, Prob)
        if Prob.N < 4
            error('MToP:PopulationSize', 'DE requires at least four individuals per task.');
        end
    end

    function run(Algo, Prob)
        Algo.validateRun(Prob);
        population = initializePopulations(Algo, Prob, Individual);
        runPairwiseDE(Algo, Prob, population);
    end

    function offspring = Generation(Algo, population)
        for i = 1:length(population)
            offspring(i) = population(i);
            A = randperm(length(population), 4);
            A(A == i) = []; x1 = A(1); x2 = A(2); x3 = A(3);

            offspring(i).Dec = population(x1).Dec + Algo.F * (population(x2).Dec - population(x3).Dec);
            offspring(i).Dec = binomialCrossover(offspring(i).Dec, population(i).Dec, Algo.CR);

            offspring(i).Dec = clipNormalizedDecisions(offspring(i).Dec);
        end
    end
end
end
