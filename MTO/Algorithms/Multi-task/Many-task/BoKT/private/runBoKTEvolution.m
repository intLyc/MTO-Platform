function runBoKTEvolution(algorithm, problem, createTrial)
%RUNBOKTEVOLUTION Shared task selection and transfer for BoKTDE and BoKTGA.
% createTrial receives an empty pool for local search and the combined
% target and source decisions for direct transfer.

% Provided by Jiang, Yi

%------------------------------- Reference --------------------------------
% @Article{Jiang2023BoKT,
%   author   = {Jiang, Yi and Zhan, Zhi-Hui and Tan, Kay Chen and Zhang, Jun},
%   journal  = {IEEE Transactions on Evolutionary Computation},
%   title    = {A Bi-Objective Knowledge Transfer Framework for Evolutionary Many-Task Optimization},
%   year     = {2023},
%   pages    = {1514-1528},
%   doi      = {10.1109/TEVC.2022.3210783},
%   volume  = {27},
%   number  = {5},
% }
%--------------------------------------------------------------------------

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

population = initializePopulations(algorithm, problem, Individual);
lambda = 0.5 * ones(1, problem.T);
target.dimension = max(problem.D);
archive = initializeArchive(algorithm, problem, population);

while algorithm.notTerminated(problem, population)
    [archive, population] = refreshArchive(algorithm, problem, archive, population);
    [centers, best] = summarizeTasks(population);
    [sources, usePool] = rankSources(population, archive, centers, problem.N);

    % Success counts accumulate across targets within this generation.
    % Columns represent local search, direct transfer and Gaussian transfer.
    attempts = zeros(1, 3);
    successes = zeros(1, 3);
    for t = 1:problem.T
        target.decisions = population{t}.Decs;
        target.best = best{t};
        target.count = problem.N;
        candidates = sources{t};
        source = candidates(randi(numel(candidates)));
        while source == t
            source = candidates(randi(numel(candidates)));
        end

        % Rankings stay fixed, but earlier targets may already have evolved.
        sourceDecisions = population{source}.Decs;
        direct = usePool(source, t);
        if ~direct
            for i = 1:problem.N
                sourceDecisions(i, :) = sourceDecisions(i, :) - centers{source} + centers{t};
            end
        end
        pool = [target.decisions; sourceDecisions];
        if ~direct
            poolMean = mean(pool, 1);
            poolStd = std(pool);
        end

        offspring = population{t};
        method = zeros(1, problem.N);
        for i = 1:problem.N
            if rand() < lambda(t)
                trial = createTrial(algorithm, target, i, []);
                method(i) = 1;
            elseif direct
                trial = createTrial(algorithm, target, i, pool);
                method(i) = 2;
            else
                trial = clipNormalizedDecisions(normrnd(poolMean, poolStd));
                method(i) = 3;
            end
            attempts(method(i)) = attempts(method(i)) + 1;
            offspring(i).Dec = trial;
            offspring(i).Dec = clipNormalizedDecisions(offspring(i).Dec);
        end
        offspring = algorithm.Evaluation(offspring, problem, t);
        [population{t}, successes] = selectSurvivors(population{t}, offspring, method, successes);

        centers{t} = mean(population{t}.Decs);
        [~, index] = min(population{t}.Objs);
        best{t} = population{t}(index).Dec;
        localRate = successes(1) / (attempts(1) + 1e-10);
        transferRate = (successes(2) + successes(3)) / (attempts(2) + attempts(3) + 1e-10);
        lambda(t) = algorithm.Sigma * lambda(t) + (1 - algorithm.Sigma) * ...
            (localRate / (transferRate + localRate));
    end
end
end

function archive = initializeArchive(algorithm, problem, population)
% Row s stores the elite from task s evaluated on each target task.
archive = cell(problem.T, problem.T);
for s = 1:problem.T
    [~, index] = min(population{s}.Objs);
    elite = population{s}(index);
    for t = 1:problem.T
        if s == t
            archive{s, t} = elite;
        else
            archive{s, t} = algorithm.Evaluation(elite, problem, t);
        end
    end
end
end

function [archive, population] = refreshArchive(algorithm, problem, archive, population)
for s = 1:problem.T
    [~, index] = min(population{s}.Objs);
    elite = population{s}(index);
    t = randi(problem.T);
    while t == s
        t = randi(problem.T);
    end
    candidate = algorithm.Evaluation(elite, problem, t);
    if candidate.Obj < archive{s, t}.Obj
        archive{s, t} = candidate;
    end
    if candidate.Obj < min(population{t}.Objs)
        [~, worst] = max(population{t}.Objs);
        population{t}(worst) = candidate;
    end
end
end

function [centers, best] = summarizeTasks(population)
centers = cell(size(population));
best = cell(size(population));
for t = 1:numel(population)
    centers{t} = mean(population{t}.Decs, 1);
    [~, index] = min(population{t}.Objs);
    best{t} = population{t}(index).Dec;
end
end

function [sources, usePool] = rankSources(population, archive, centers, count)
numTasks = numel(population);
objective = inf(numTasks);
for t = 1:numTasks
    for s = 1:numTasks
        if s ~= t
            objective(s, t) = archive{s, t}.Obj;
        end
    end
end
objectiveRank = rankColumns(objective);
distance = distributionDistances(population, centers, count);
distanceRank = rankColumns(distance);
usePool = objectiveRank < distanceRank;

% Dominance uses the original values, preserving ties and task order.
sources = cell(1, numTasks);
for t = 1:numTasks
    values = objective(:, t);
    distances = distance(:, t);
    dominated = false(1, numTasks);
    for s = 1:numTasks
        dominated(s) = any((values <= values(s) & distances < distances(s)) | ...
            (values < values(s) & distances <= distances(s)));
    end
    sources{t} = find(~dominated);
end
end

function ranks = rankColumns(values)
% Equal values retain their original order and receive distinct ranks.
numTasks = size(values, 1);
ranks = zeros(size(values));
for t = 1:numTasks
    [~, order] = sort(values(:, t), 'ascend');
    ranks(order, t) = 0:numTasks-1;
end
end

function distance = distributionDistances(population, centers, count)
numTasks = numel(population);
means = cell(1, numTasks);
covariances = cell(1, numTasks);
for t = 1:numTasks
    decisions = population{t}.Decs;
    for i = 1:count
        decisions(i, :) = decisions(i, :) - centers{t};
    end
    means{t} = mean(decisions)';
    covariances{t} = cov(decisions);
end

% Symmetric KL divergence between the two centered populations.
distance = inf(numTasks);
for t = 1:numTasks
    for s = t+1:numTasks
        forward = mvgkl(means{t}, means{s}, covariances{t}, covariances{s});
        reverse = mvgkl(means{s}, means{t}, covariances{s}, covariances{t});
        distance(t, s) = 0.5 * (forward + reverse);
        distance(s, t) = distance(t, s);
    end
end
end

function [population, successes] = selectSurvivors(population, offspring, method, successes)
% Offspring precede parents so stable sorting favors offspring on a tie.
combined = [offspring, population];
[~, order] = sort(combined.Objs, 'ascend');
count = numel(method);
for i = 1:count
    population(i) = combined(order(i));
    if order(i) <= count
        choice = method(order(i));
        successes(choice) = successes(choice) + 1;
    end
end
end
