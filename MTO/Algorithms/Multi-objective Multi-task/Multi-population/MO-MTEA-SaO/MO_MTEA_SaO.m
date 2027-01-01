classdef MO_MTEA_SaO < Algorithm
% <Multi-task> <Multi-objective> <None/Constrained> <Year: 2023>

%% Multiobjective version of MTEA-SaO
%% With Slovers (NSGA-II + SPEA2-DE)

%------------------------------- Reference --------------------------------
% @Article{Li2023MTEA-SaO,
%   title      = {Multitasking Optimization via an Adaptive Solver Multitasking Evolutionary Framework},
%   author     = {Yanchi Li and Wenyin Gong and Shuijia Li},
%   journal    = {Information Sciences},
%   year       = {2023},
%   issn       = {0020-0255},
%   doi        = {10.1016/j.ins.2022.10.099},
%   url        = {https://www.sciencedirect.com/science/article/pii/S0020025522012191},
%   volume  = {630},
%   pages   = {688-712},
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
    TGap = 10
    TNum = 10
    SaGap = 70
    Memory = 30
    GA_MuC = 20
    GA_MuM = 15
    DE_F = 0.5
    DE_CR = 0.9
end

methods
    function parameter = getParameter(Algo)
        parameter = {'TGap: Transfer gap', num2str(Algo.TGap), ...
                'TNum: Transfer number', num2str(Algo.TNum), ...
                'SaGap: Self adaptive gap', num2str(Algo.SaGap), ...
                'Memory: Memory length', num2str(Algo.Memory), ...
                'MuC: GA Simulated Binary Crossover', num2str(Algo.GA_MuC), ...
                'MuM: GA Polynomial Mutation', num2str(Algo.GA_MuM), ...
                'F: DE Mutation Factor', num2str(Algo.DE_F), ...
                'CR: DE Crossover Probability', num2str(Algo.DE_CR)};
    end

    function Algo = setParameter(Algo, parameter_cell)
        count = 1;
        Algo.TGap = str2num(parameter_cell{count}); count = count + 1;
        Algo.TNum = str2num(parameter_cell{count}); count = count + 1;
        Algo.SaGap = str2num(parameter_cell{count}); count = count + 1;
        Algo.Memory = str2num(parameter_cell{count}); count = count + 1;
        Algo.GA_MuC = str2num(parameter_cell{count}); count = count + 1;
        Algo.GA_MuM = str2double(parameter_cell{count}); count = count + 1;
        Algo.DE_F = str2double(parameter_cell{count}); count = count + 1;
        Algo.DE_CR = str2double(parameter_cell{count}); count = count + 1;
    end

    function run(Algo, Prob)
        % Initialization
        population = initializePopulations(Algo, Prob, Individual);
        STNum = 2; % Strategy num
        STN = []; % Strategy population size
        STN(1, :, :) = ones(Prob.T, STNum) * fix(Prob.N / STNum);
        STN(1, :, end) = Prob.N - sum(STN(1, :, 1:end - 1), 3);
        succ = []; fail = [];

        while Algo.notTerminated(Prob, population)
            succ_iter = zeros(Prob.T, STNum);
            fail_iter = zeros(Prob.T, STNum);
            for t = 1:Prob.T
                parent = population{t};
                median_Obj{t} = median(parent.Objs, 1); median_CV(t) = median(parent.CVs);

                % Knowledge Transfer, only use for generate child
                if Prob.T > 1 && Algo.TNum > 0 && mod(Algo.Gen, Algo.TGap) == 0 && ...
                        mod(Algo.Gen - 1, Algo.SaGap) + 1 < Algo.SaGap - Algo.Memory
                    transfer_pop = Algo.Transfer([population(1:t - 1), population(t + 1:end)]);
                    replace = randperm(length(parent), length(transfer_pop));
                    parent(replace) = transfer_pop;
                end

                for st = 1:STNum
                    if st == 1
                        STIdx = 1:STN(Algo.Gen - 1, t, st);
                    else
                        STIdx = sum(STN(Algo.Gen - 1, t, 1:st - 1)) + 1:sum(STN(Algo.Gen - 1, t, 1:st));
                    end
                    if isempty(STIdx)
                        continue;
                    end
                    switch st
                        case 1
                            offspring = Algo.Generation_GA(parent(STIdx));
                            offspring = Algo.Evaluation(offspring, Prob, t);
                            pop_temp = [population{t}(STIdx), offspring];
                            rank = NSGA2Sort(pop_temp);
                            population{t}(STIdx) = pop_temp(rank(1:length(STIdx)));
                        case 2
                            offspring = Algo.Generation_DE(parent(STIdx));
                            offspring = Algo.Evaluation(offspring, Prob, t);
                            pop_temp = [population{t}(STIdx), offspring];
                            population{t}(STIdx) = Selection_SPEA2(pop_temp, length(STIdx));
                    end

                    cv = population{t}(STIdx).CVs;
                    obj = population{t}(STIdx).Objs;
                    succ_iter(t, st) = sum(cv < median_CV(t) | ...
                        (cv == median_CV(t) & any(obj < median_Obj{t}, 2)));
                    fail_iter(t, st) = sum(cv > median_CV(t) | ...
                        (cv == median_CV(t) & all(obj > median_Obj{t}, 2)));
                end
            end

            succ = [succ; succ_iter]; fail = [fail; fail_iter];
            if size(succ, 1) > Algo.Memory * Prob.T
                % Keep whole generations so each strided slice retains its task.
                first = size(succ, 1) - Algo.Memory * Prob.T + 1;
                succ = succ(first:end, :);
                fail = fail(first:end, :);
            end

            % Update population size
            for t = 1:Prob.T
                succ_t = succ(t:Prob.T:end, :);
                fail_t = fail(t:Prob.T:end, :);

                for st = 1:STNum
                    if (sum(succ_t(:, st)) + sum(fail_t(:, st))) == 0
                        succ_p(st) = 0.01;
                    else
                        succ_p(st) = sum(succ_t(:, st)) / (sum(succ_t(:, st)) + sum(fail_t(:, st))) + 0.01;
                    end
                end

                succ_old = reshape(STN(Algo.Gen - 1, t, :) ./ sum(STN(Algo.Gen - 1, t, :)), [1, STNum]);
                succ_p = succ_old ./ 2 + succ_p;
                succ_p = succ_p ./ sum(succ_p);

                if mod(Algo.Gen, Algo.SaGap) == 0
                    N = fix(succ_p * Prob.N);
                    N(end) = Prob.N - sum(N(1:end - 1));
                    STN(Algo.Gen, t, :) = N;
                    population{t} = population{t}(randperm(length(population{t})));
                else
                    STN(Algo.Gen, t, :) = STN(Algo.Gen - 1, t, :);
                end
            end
        end
    end

    function transfer_pop = Transfer(Algo, archive)
        % random transfer
        % All tasks have Prob.N individuals and each parent slot is used once.
        for i = 1:min(Algo.TNum, numel(archive{1}))
            rand_t = randi([1, length(archive)]);
            rand_p = randi([1, length(archive{rand_t})]);
            transfer_pop(i) = archive{rand_t}(rand_p);
        end
    end

    function offspring = Generation_GA(Algo, population)
        if length(population) <= 1
            offspring = population;
            for i = 1:length(population)
                offspring(i).Dec = polynomialMutation(population(i).Dec, Algo.GA_MuM);
            end
            return;
        end
        indorder = randperm(length(population));
        count = 1;
        for i = 1:ceil(length(population) / 2)
            p1 = indorder(i);
            p2 = indorder(i + fix(length(population) / 2));
            offspring(count) = population(p1);
            offspring(count + 1) = population(p2);

            [offspring(count).Dec, offspring(count + 1).Dec] = simulatedBinaryCrossover(population(p1).Dec, population(p2).Dec, Algo.GA_MuC);

            offspring(count).Dec = polynomialMutation(offspring(count).Dec, Algo.GA_MuM);
            offspring(count + 1).Dec = polynomialMutation(offspring(count + 1).Dec, Algo.GA_MuM);

            for x = count:count + 1
                offspring(x).Dec = clipNormalizedDecisions(offspring(x).Dec);
            end
            count = count + 2;
        end
        offspring = offspring(1:length(population));
    end

    function offspring = Generation_DE(Algo, population)
        if length(population) < 4
            offspring = population;
            for i = 1:length(population)
                offspring(i).Dec = polynomialMutation(population(i).Dec, Algo.GA_MuM);
            end
            return;
        end
        for i = 1:length(population)
            offspring(i) = population(i);
            A = randperm(length(population), 4);
            A(A == i) = []; x1 = A(1); x2 = A(2); x3 = A(3);

            offspring(i).Dec = population(x1).Dec + Algo.DE_F * (population(x2).Dec - population(x3).Dec);
            offspring(i).Dec = binomialCrossover(offspring(i).Dec, population(i).Dec, Algo.DE_CR);

            offspring(i).Dec = clipNormalizedDecisions(offspring(i).Dec);
        end
    end
end
end
