classdef MO_MaTDE < Algorithm
% <Many-task> <Multi-objective> <None/Constrained> <Year: 2020>

%------------------------------- Reference --------------------------------
% @article{Chen2020MaTDE,
%   author     = {Chen, Yongliang and Zhong, Jinghui and Feng, Liang and Zhang, Jun},
%   journal    = {IEEE Transactions on Emerging Topics in Computational Intelligence},
%   title      = {An Adaptive Archive-Based Evolutionary Framework for Many-Task Optimization},
%   year       = {2020},
%   number     = {3},
%   pages      = {369-384},
%   volume     = {4},
%   doi        = {10.1109/TETCI.2019.2916051},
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
    Alpha = 0.1
    ArcUpdate = 0.2
    Shrink = 0.8
    Ro = 0.8
    ArcMultip = 3
    LF = 0.1
    UF = 2
    LCR = 0.1
    UCR = 0.9
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'Alpha: Knowledge Transfer Rate', num2str(Algo.Alpha), ...
            'ArcUpdate: Archive Update Rate', num2str(Algo.ArcUpdate), ...
            'Shrink: Reward Shrink Rate', num2str(Algo.Shrink), ...
            'Ro: Attenuation Coefficient', num2str(Algo.Ro), ...
            'ArcMultip: Multiples of population size', num2str(Algo.ArcMultip), ...
            'LF: F Lower Bound', num2str(Algo.LF), ...
            'UF: F Upper Bound', num2str(Algo.UF), ...
            'LCR: CR Lower Bound', num2str(Algo.LCR), ...
            'UCR: CR Upper Bound', num2str(Algo.UCR)};
    end

    function Algo = setParameter(Algo, Parameter)
        Algo.Alpha = str2double(Parameter{1});
        Algo.ArcUpdate = str2double(Parameter{2});
        Algo.Shrink = str2double(Parameter{3});
        Algo.Ro = str2double(Parameter{4});
        Algo.ArcMultip = str2double(Parameter{5});
        Algo.LF = str2double(Parameter{6});
        Algo.UF = str2double(Parameter{7});
        Algo.LCR = str2double(Parameter{8});
        Algo.UCR = str2double(Parameter{9});
    end

    function run(Algo, Prob)
        % Initialization
        population = initializePopulations(Algo, Prob, Individual_DE);
        for t = 1:Prob.T
            rank = NSGA2Sort(population{t});
            population{t} = population{t}(rank);
        end
        possibility = zeros(Prob.T, Prob.T);
        reward = ones(Prob.T, Prob.T);
        archive = cell(1, Prob.T);
        for t = 1:Prob.T
            for i = 1:length(population{t})
                archive = Algo.putarchive(archive, t, population{t}(i), Prob.N);
            end
        end

        while Algo.notTerminated(Prob, population)
            for t = 1:Prob.T
                if rand() > Algo.Alpha
                    for i = 1:length(population{t})
                        population{t}(i).F = Algo.LF + (Algo.UF - Algo.LF) * rand();
                        population{t}(i).CR = Algo.LCR + (Algo.UCR - Algo.LCR) * rand();
                    end

                    % Generation
                    offspring = Algo.Generation(population{t});
                    % Evaluation
                    offspring = Algo.Evaluation(offspring, Prob, t);
                    % Selection
                    population{t} = [population{t}, offspring];
                    rank = NSGA2Sort(population{t});
                    population{t} = population{t}(rank(1:Prob.N));
                else
                    % Knowledge transfer
                    [transfer_task, possibility] = Algo.adaptivechoose(t, Prob.T, archive, reward, possibility, Prob.D);

                    % Crossover
                    for i = 1:length(population{t})
                        CR = Algo.LCR + (Algo.UCR - Algo.LCR) * rand();
                        offspring(i) = population{t}(i);
                        r1 = randi(length(population{transfer_task}));
                        offspring(i).Dec = binomialCrossover(offspring(i).Dec, population{transfer_task}(r1).Dec, CR);
                    end

                    % Evaluation
                    [offspring, flag] = Algo.Evaluation(offspring, Prob, t);
                    % Selection
                    population{t} = [population{t}, offspring];
                    rank = NSGA2Sort(population{t});
                    population{t} = population{t}(rank(1:Prob.N));

                    if flag % Best updated
                        reward(t, transfer_task) = reward(t, transfer_task) / Algo.Shrink;
                    else
                        reward(t, transfer_task) = reward(t, transfer_task) * Algo.Shrink;
                    end
                end
                % update archive
                for i = 1:length(population{t})
                    if rand() < Algo.ArcUpdate
                        archive = Algo.putarchive(archive, t, population{t}(i), Prob.N);
                    end
                end
            end
        end
    end

    function offspring = Generation(Algo, population)
        count = length(population);
        offspring = reshape(population(1:count), 1, []);
        for i = 1:count
            donor = randi(count);
            while donor == i
                donor = randi(count);
            end
            offspring(i).Dec = population(i).Dec + ...
                population(i).F * (population(donor).Dec - population(i).Dec);
            offspring(i).Dec = binomialCrossover(offspring(i).Dec, population(i).Dec, population(i).CR);
            reset = rand(1, length(offspring(i).Dec));
            offspring(i).Dec = BoundaryRandomReset(offspring(i).Dec, reset);
        end
    end

    function [num, possibility] = adaptivechoose(Algo, task_idx, T, archive, reward, possibility, Dim)
        similarity = Algo.calSIM(task_idx, T, archive, Dim);
        total = 0;
        for source = 1:T
            if source == task_idx, continue; end
            possibility(task_idx, source) = Algo.Ro * possibility(task_idx, source) + ...
                reward(task_idx, source) / (1 + log(1 + similarity(source, 1)));
            total = total + possibility(task_idx, source);
        end

        % Preserve per-term normalization and the original loop order.
        threshold = rand;
        cumulative = 0;
        for num = 1:T
            if num == task_idx, continue; end
            cumulative = cumulative + possibility(task_idx, num) / total;
            if cumulative >= threshold, break; end
        end
    end

    function archive = putarchive(Algo, archive, task_idx, individual, N)
        capacity = Algo.ArcMultip * N;
        count = size(archive{task_idx}, 1);
        if count < capacity
            index = count + 1;
        else
            index = ceil(rand * capacity);
            while index == 0
                index = ceil(rand * capacity);
            end
        end
        archive{task_idx}(index, 1) = individual;
    end

    function similarity = calSIM(Algo, task_idx, T, archive, Dim)
        targetFactor = [];
        for source = 1:T
            if task_idx ~= source
                width = min(Dim(task_idx), Dim(source));
                [similarity(source, 1), targetFactor] = archiveDivergence( ...
                    Algo, archive, task_idx, source, width, targetFactor);
            end
        end
    end

    function COV = getCov(Algo, task_idx, archive, NVARS)
        decisions = archiveDecisions(archive{task_idx}, NVARS);
        COV = cov(decisions);
    end

    function tr = getTrace(Algo, inv_cov1, cov2)
        % KLD first step
        fmatrix = inv_cov1 * cov2;
        tr = sum(diag(fmatrix));
    end

    function u = getMul(Algo, t0, t1, archive, NVARS, invcov)
        first = archiveDecisions(archive{t0}, NVARS);
        second = archiveDecisions(archive{t1}, NVARS);
        u0 = mean(first);
        u1 = mean(second);
        u = (u1 - u0) * invcov * (u1 - u0)';
    end
end
end

function values = archiveDecisions(entries, width)
% Compare both archives in the smaller decision space.
count = size(entries, 1);
% Built-in archives are columns of padded row vectors. Stack them
% once; custom or mixed-width entries retain the prefix extraction.
if count > 0 && iscolumn(entries) && strcmp(class(entries), 'Individual_DE')
    rows = {entries.Dec};
    if all(cellfun('size', rows, 1) == 1) && all(cellfun('size', rows, 2) == size(rows{1}, 2))
        values = vertcat(rows{:});
        values = full(values(:, 1:width));
        return;
    end
end
values = zeros(count, width);
for i = 1:count
    values(i, :) = entries(i).Dec(1:width);
end
end

function [value, factor] = archiveDivergence(algorithm, archive, target, source, width, factor)
% Symmetric Gaussian KL divergence between the two archives.
targetCov = algorithm.getCov(target, archive, width);
sourceCov = algorithm.getCov(source, archive, width);
% Consecutive sources often use the same target subspace. Still
% dispatch both covariance methods and compare their actual target
% matrix before reusing a factorization within this calSIM call.
if isempty(factor) || ~isa(targetCov,'double') || ~isa(factor.covariance,'double') || ...
        ~isequal(factor.covariance, targetCov)
    factor.covariance = targetCov;
    factor.determinant = det(targetCov);
    factor.inverse = pinv(targetCov);
end
targetDet = factor.determinant;
targetInv = factor.inverse;
sourceDet = det(sourceCov);
sourceInv = pinv(sourceCov);

forwardTrace = algorithm.getTrace(sourceInv, targetCov);
forwardMean = algorithm.getMul(target, source, archive, width, sourceInv);
if targetDet < 1e-3, targetDet = 0.001; end
if sourceDet < 1e-3, sourceDet = 0.001; end
forward = abs(0.5 * (forwardTrace + forwardMean - width + log(sourceDet / targetDet)));
reverseTrace = algorithm.getTrace(targetInv, sourceCov);
reverseMean = algorithm.getMul(source, target, archive, width, targetInv);
reverse = abs(0.5 * (reverseTrace + reverseMean - width + log(targetDet / sourceDet)));
value = 0.5 * (forward + reverse);
end
