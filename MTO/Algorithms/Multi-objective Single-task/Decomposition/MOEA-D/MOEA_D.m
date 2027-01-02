classdef MOEA_D < Algorithm
% <Single-task> <Multi-objective> <None/Constrained> <Year: 2007>

%------------------------------- Reference --------------------------------
% @article{Zhang2007MOEAD,
%   title      = {MOEA/D: A Multiobjective Evolutionary Algorithm Based on Decomposition},
%   author     = {Zhang, Qingfu and Li, Hui},
%   journal    = {IEEE Transactions on Evolutionary Computation},
%   number     = {6},
%   pages      = {712-731},
%   volume     = {11},
%   year       = {2007}
%   doi        = {10.1109/TEVC.2007.892759},
% }
%--------------------------------------------------------------------------

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

% The code implementation is referenced from PlatEMO(https://github.com/BIMK/PlatEMO).
%------------------------------- Copyright --------------------------------
% Copyright (c) 2022 BIMK Group. You are free to use the PlatEMO for
% research purposes. All publications which use this platform or any code
% in the platform should acknowledge the use of "PlatEMO" and reference "Ye
% Tian, Ran Cheng, Xingyi Zhang, and Yaochu Jin, PlatEMO: A MATLAB platform
% for evolutionary multi-objective optimization [educational forum], IEEE
% Computational Intelligence Magazine, 2017, 12(4): 73-87".
%--------------------------------------------------------------------------

properties (SetAccess = public)
    Type = 1
    MuC = 20
    MuM = 15
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'Decomposition Type', num2str(Algo.Type), ...
                'MuC: Simulated Binary Crossover', num2str(Algo.MuC), ...
                'MuM: Polynomial Mutation', num2str(Algo.MuM)};
    end

    function setParameter(Algo, Parameter)
        i = 1;
        Algo.Type = str2double(Parameter{i}); i = i + 1;
        Algo.MuC = str2double(Parameter{i}); i = i + 1;
        Algo.MuM = str2double(Parameter{i}); i = i + 1;
    end

    function [W, N, DT] = validateRun(~, Prob)
        [W, N, DT] = moeadWeights(Prob, true);
    end

    function run(Algo, Prob)
        [W, N, DT] = Algo.validateRun(Prob);
        for t = 1:Prob.T
            % Detect the neighbours of each solution
            B{t} = pdist2(W{t}, W{t});
            [~, B{t}] = sort(B{t}, 2);
            B{t} = B{t}(:, 1:DT{t});
            if Algo.Type == 1
                directions{t} = W{t} ./ sqrt(sum(W{t}.^2, 2));
            end

            population{t} = Initialization_One(Algo, Prob, t, Individual, N{t});

            Z{t} = min(population{t}.Objs, [], 1);
            if N{t} < Prob.N % Fill population
                population{t}(N{t} + 1:Prob.N) = population{t}(1:Prob.N - N{t});
            end
        end

        while Algo.notTerminated(Prob, population)
            % Generation
            for t = 1:Prob.T
                for i = 1:N{t}
                    % Choose the parents
                    P = B{t}(i, randperm(size(B{t}, 2)));
                    % Generate an offspring
                    offspring = Algo.Generation(population{t}(P(1:2)));
                    offspring = Algo.Evaluation(offspring, Prob, t);
                    % Update the ideal point
                    Z{t} = min(Z{t}, offspring.Obj);

                    % Update the neighbours
                    switch Algo.Type
                        case 1
                            unit = directions{t}(P, :);
                            g_old = pbiScore(population{t}(P).Objs - Z{t}, unit);
                            g_new = pbiScore(offspring.Obj - Z{t}, unit);
                        case 2
                            % Tchebycheff approach
                            g_old = max(abs(population{t}(P).Objs - repmat(Z{t}, DT{t}, 1)) .* W{t}(P, :), [], 2);
                            g_new = max(repmat(abs(offspring.Obj - Z{t}), DT{t}, 1) .* W{t}(P, :), [], 2);
                        case 3
                            % Tchebycheff approach with normalization
                            span = max(population{t}.Objs, [], 1) - Z{t};
                            span(span == 0) = 1; % Leave constant objectives unscaled.
                            g_old = max(abs(population{t}(P).Objs - Z{t}) ./ span .* W{t}(P, :), [], 2);
                            g_new = max(abs(offspring.Obj - Z{t}) ./ span .* W{t}(P, :), [], 2);
                        case 4
                            % Modified Tchebycheff approach
                            g_old = max(abs(population{t}(P).Objs - repmat(Z{t}, DT{t}, 1)) ./ W{t}(P, :), [], 2);
                            g_new = max(repmat(abs(offspring.Obj - Z{t}), DT{t}, 1) ./ W{t}(P, :), [], 2);
                    end
                    CVO = offspring.CV;
                    CVP = population{t}(P).CVs;
                    population{t}(P(g_old >= g_new & CVP == CVO | CVP > CVO)) = offspring;
                end
                if N{t} < Prob.N % Fill population
                    population{t}(N{t} + 1:Prob.N) = population{t}(1:Prob.N - N{t});
                end
            end
        end
    end

    function offspring = Generation(Algo, population)
        for i = 1:ceil(length(population) / 2)
            p1 = i; p2 = i + fix(length(population) / 2);
            offspring(i) = population(p1);
            offspring(i).Dec = simulatedBinaryCrossover(population(p1).Dec, population(p2).Dec, Algo.MuC);
            offspring(i).Dec = polynomialMutation(offspring(i).Dec, Algo.MuM);
            offspring(i).Dec = clipNormalizedDecisions(offspring(i).Dec);
        end
    end
end
end

function score = pbiScore(delta, unit)
% Project directly so the ideal point has score zero and nearly parallel
% vectors retain a real perpendicular distance.
projection = sum(delta .* unit, 2);
residual = delta - projection .* unit;
score = projection + 5 * sqrt(sum(residual.^2, 2));
end
