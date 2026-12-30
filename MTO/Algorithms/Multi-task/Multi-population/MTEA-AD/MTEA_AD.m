classdef MTEA_AD < Algorithm
% <Multi-task/Many-task> <Single-objective> <None/Constrained> <Year: 2022>

%------------------------------- Reference --------------------------------
% @Article{Wang2022MTEA-AD,
%   title      = {Solving Multi-task Optimization Problems with Adaptive Knowledge Transfer via Anomaly Detection},
%   author     = {Wang, Chao and Liu, Jing and Wu, Kai and Wu, Zhaoyang},
%   journal    = {IEEE Transactions on Evolutionary Computation},
%   year       = {2022},
%   pages      = {304-318},
%   doi        = {10.1109/TEVC.2021.3068157},
%   volume  = {26},
%   number  = {2},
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
    TRP = 0.1
    MuC = 2
    MuM = 5
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'TRP: Probability of the Knowledge Transfer', num2str(Algo.TRP), ...
                'MuC: Simulated Binary Crossover', num2str(Algo.MuC), ...
                'MuM: Polynomial Mutation', num2str(Algo.MuM)};
    end

    function Algo = setParameter(Algo, Parameter)
        i = 1;
        Algo.TRP = str2double(Parameter{i}); i = i + 1;
        Algo.MuC = str2double(Parameter{i}); i = i + 1;
        Algo.MuM = str2double(Parameter{i}); i = i + 1;
    end

    function run(Algo, Prob)
        % Initialization
        population = initializePopulations(Algo, Prob, Individual);
        epsilon = zeros(1, Prob.T); % Parameter of the anomaly detection model

        while Algo.notTerminated(Prob, population)
            for t = 1:Prob.T
                % Generation
                offspring = Algo.Generation(population{t});

                % Knowledge Transfer
                if rand() < Algo.TRP
                    if Algo.Gen == 1
                        NL = 1;
                    else
                        NL = epsilon(t);
                    end

                    kpool = 1:Prob.T; kpool(kpool == t) = [];
                    kpool = kpool(randperm(Prob.T - 1, min(Prob.T - 1, 10))); % Reduce time complexity in many-task
                    his_pop_dec = [];
                    for k = kpool
                        his_pop_dec = [his_pop_dec; population{k}.Decs];
                    end

                    tfsol = Algo.learn_anomaly_detection(offspring.Decs, his_pop_dec, NL);

                    transfer_pop = Individual.empty();
                    for i = 1:size(tfsol, 1)
                        c = Individual();
                        c.Dec = tfsol(i, :);
                        c.Dec = clipNormalizedDecisions(c.Dec);
                        transfer_pop = [transfer_pop, c];
                    end

                    % Evaluation
                    offspring = Algo.Evaluation(offspring, Prob, t);
                    transfer_pop = Algo.Evaluation(transfer_pop, Prob, t);
                    % Selection
                    [population{t}, rank] = selectEliteSurvivors(population{t}, [offspring, transfer_pop]);
                    succ_num = sum(rank(1:length(population{t})) > length(population{t}) + length(offspring));
                    % Parameter adaptation strategy via elitism
                    epsilon(t) = succ_num ./ size(tfsol, 1);
                else
                    % Evaluation
                    offspring = Algo.Evaluation(offspring, Prob, t);
                    % Selection
                    population{t} = selectEliteSurvivors(population{t}, offspring);
                end
            end
        end
    end

    function offspring = Generation(Algo, population)
        indorder = randperm(length(population));
        count = 1;
        for i = 1:ceil(length(population) / 2)
            p1 = indorder(i);
            p2 = indorder(i + fix(length(population) / 2));
            offspring(count) = population(p1);
            offspring(count + 1) = population(p2);

            [offspring(count).Dec, offspring(count + 1).Dec] = simulatedBinaryCrossover(population(p1).Dec, population(p2).Dec, Algo.MuC);

            offspring(count).Dec = polynomialMutation(offspring(count).Dec, Algo.MuM);
            offspring(count + 1).Dec = polynomialMutation(offspring(count + 1).Dec, Algo.MuM);

            swap_indicator = (rand(1, length(population(p1).Dec)) < 0.5);
            temp = offspring(count).Dec(swap_indicator);
            offspring(count).Dec(swap_indicator) = offspring(count + 1).Dec(swap_indicator);
            offspring(count + 1).Dec(swap_indicator) = temp;

            for x = count:count + 1
                offspring(x).Dec = clipNormalizedDecisions(offspring(x).Dec);
            end
            count = count + 2;
        end
    end

    function tfsol = learn_anomaly_detection(Algo, curr_pop, his_pop, NL)
        %% Learning anomaly detection model of task tn
        % Input: curr_pop (Dec matrix), his_pop (Dec matrix), NL (anomaly detection parameter)
        % Output: tfsol (candidate transferred solutions)

        % Sample, make sure that the fitted covariance is a square, symmetric, positive definite matrix.
        nsamples = floor(0.01 * size(curr_pop, 1));
        randMat = rand(nsamples, size(curr_pop, 2));
        curr_pop = [curr_pop; randMat];

        % Fit
        mmean = mean(curr_pop);
        sstd1 = cov(curr_pop);
        sstd = sstd1 + (10e-6) * eye(size(curr_pop, 2));

        % Calculate the scores
        [Dec, ~] = unique(his_pop, 'rows');
        Y = mvnpdf(Dec(:, 1:size(curr_pop, 2)), mmean, sstd);

        % Select the candidate transferred solutions
        [~, ii] = sort(Y, 'descend');
        if NL == 0
            mm = Y(1); % Ensure that the number of transferred individuals is not 0
        else
            mm = Y(ii(ceil(size(Y, 1) * NL)));
        end

        % Count the number of candidate transferred solutions
        tte = Y >= mm;
        tfsol = Dec(tte, :);
    end
end
end
