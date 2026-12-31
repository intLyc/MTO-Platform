classdef MMTO_TGT < Algorithm
% <Multi-task/Many-task> <Multi-objective> <None/Constrained> <Year: 2026>

%------------------------------- Reference --------------------------------
% @Article{Zhang2026MMTO-TGT,
%   title    = {Topology-Guided Knowledge Transfer for Multiobjective Multitask Optimization},
%   author   = {Zhang, Tingyu and Wu, Xinyi and Gong, Wenyin and Li, Shuijia and Li, Yanchi and Qin, A. K.}
%   journal  = {IEEE Transactions on Evolutionary Computation},
%   year     = {2026},
%   doi      = {10.1109/TEVC.2026.3696355},
% }
%--------------------------------------------------------------------------

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

properties (SetAccess = private)
    Tau = 0.1
    H = 8
    KP = 0.15
    Alpha = 0.6
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'Tau', num2str(Algo.Tau), ...
                'H', num2str(Algo.H), ...
                'KP', num2str(Algo.KP), ...
                'Alpha', num2str(Algo.Alpha)};
    end

    function Algo = setParameter(Algo, Parameter)
        Algo.Tau = str2double(Parameter{1});
        Algo.H = str2double(Parameter{2});
        Algo.KP = str2double(Parameter{3});
        Algo.Alpha = str2double(Parameter{4});
    end

    function validateRun(Algo, Prob)
        initial = Prob.N * Prob.T;
        if Prob.maxFE <= initial, return; end
        validateattributes(Algo.KP, {'numeric'}, {'real','scalar','>=',0,'<=',1}, class(Algo), 'KP');
        if Prob.T < 2
            error('MToP:IncompatiblePair', 'MMTO_TGT requires a different task for transfer.');
        end
        % After the first generation the transfer probability lies in
        % [0.1, 0.5]. Check only branches reachable within this budget.
        adaptive = Prob.maxFE > 2 * initial;
        if (adaptive || Algo.KP < 1) && Prob.N < 4
            error('MToP:PopulationSize', 'MMTO_TGT needs N >= 4 for within-task mutation.');
        end
        if ~adaptive && Algo.KP == 0, return; end
        if mod(Prob.N, 2) ~= 0
            error('MToP:PopulationSize', 'MMTO_TGT needs an even N to form two halves.');
        end
        units = min(prod(Algo.mapSize(Prob), 2));
        if ~isfinite(Algo.H) || Algo.H < 2 || Algo.H > units || Algo.H ~= fix(Algo.H)
            error('MToP:PopulationSize', 'MMTO_TGT needs an integer H from 2 to %d for this SOM grid.', units);
        end
    end

    function run(Algo, Prob)
        Algo.validateRun(Prob);
        mapSizes = Algo.mapSize(Prob);
        population = initializePopulations(Algo, Prob, Individual_DE);
        fitness = cell(1, Prob.T);
        archive = cell(1, Prob.T);
        offspring = cell(1, Prob.T);
        maps = cell(1, Prob.T);
        neighbors = cell(1, Prob.T);
        bestUnits = cell(1, Prob.T);
        useTransfer = false(1, Prob.T);
        transferRate = repmat(Algo.KP, 1, Prob.T);
        % Rows correspond to within-task DE and cross-task transfer.
        gain = zeros(2, Prob.T);
        samples = zeros(2, Prob.T);
        contribution = zeros(2, Prob.T);
        for t = 1:Prob.T
            [population{t}, fitness{t}] = Selection_SPEA2(population{t}, Prob.N);
            archive{t} = Individual_DE.empty();
            for i = 1:Prob.N
                population{t}(i).F = rand() + 0.2;
                population{t}(i).CR = rand();
            end
        end

        while Algo.notTerminated(Prob, population)
            % Choose all partners before generating offspring. Each map
            % uses the same generation and the original order of RNG draws.
            for t = 1:Prob.T
                k = randi(Prob.T);
                while k == t, k = randi(Prob.T); end
                useTransfer(t) = rand < transferRate(t);
                if ~useTransfer(t), continue; end
                target = population{t}(1:Prob.N / 2);
                source = population{k}(1:Prob.N / 2);
                training = [target.Decs; source.Decs];
                maps{t} = som_randinit(training, 'msize', mapSizes(t, :));
                maps{t} = som_batchtrain(maps{t}, training, ...
                    'radius', [1, 0.8, 0.5, 0.3, 0.2, 0.1], 'trainlen', 6, 'neigh', 'gaussian');
                neighbors{t} = som_neighbors(maps{t}, Algo.H);
                bestUnits{t} = som_bmus(maps{t}, training);
            end
            for t = 1:Prob.T
                if useTransfer(t)
                    offspring{t} = Algo.Transfer(Prob, population, t, maps, neighbors, bestUnits);
                else
                    offspring{t} = Algo.Generate(Prob, population, archive, fitness, t);
                end
            end

            for t = 1:Prob.T
                % Transfer evaluates each half as it is generated. Local DE
                % evaluates here and alone maintains the mutation archive.
                if ~useTransfer(t)
                    offspring{t} = Algo.Evaluation(offspring{t}, Prob, t);
                end
                candidates = [population{t}, offspring{t}];
                [population{t}, fitness{t}, selected, allFitness] = Selection_SPEA2(candidates, Prob.N);
                if ~useTransfer(t)
                    archive{t} = [archive{t}, candidates(~selected)];
                    limit = 2 * numel(population{t});
                    if numel(archive{t}) > limit
                        archive{t} = archive{t}(randperm(numel(archive{t}), limit));
                    end
                end

                % Accumulate fitness improvements and HV contributions in
                % the same order for both strategies.
                normalized = (allFitness - min(allFitness)) ./ (max(allFitness) - min(allFitness));
                objectives = candidates.Objs;
                hv = Algo.CalHV(objectives, max(objectives, [], 1) * 1.1, 1, 10000);
                improvement = max(normalized(1:Prob.N) - normalized(Prob.N + 1:end), 0);
                hv = hv ./ (max(hv) + eps);
                strategy = 1 + useTransfer(t);
                gain(strategy, t) = gain(strategy, t) + sum(improvement) + sum(hv);
                samples(strategy, t) = samples(strategy, t) + Prob.N;
                if samples(2, t) > 0 && Algo.Gen > (Prob.maxFE / (Prob.T * Prob.N)) * 0.1
                    averages = gain(:, t) ./ samples(:, t);
                    contribution(:, t) = Algo.Alpha * contribution(:, t) + ...
                        (1 - Algo.Alpha) * (averages ./ sum(averages));
                    share = contribution(2, t) / sum(contribution(:, t));
                    transferRate(t) = transferRate(t) + 0.1 * (share - 0.5);
                end
                transferRate(t) = max(min(transferRate(t), 0.5), 0.1);
            end
        end
    end

    function offspring = Generate(Algo, Prob, population, archive, fitness, t)
        [~, rank] = sort(fitness{t});
        [~, rank] = sort(rank);
        offspring = population{t};
        for i = 1:Prob.N
            % Parameter disturbance
            offspring(i).F = cauchyrnd(population{t}(i).F, 0.1);
            while (offspring(i).F <= 0.2)
                offspring(i).F = cauchyrnd(population{t}(i).F, 0.1);
            end
            offspring(i).F(offspring(i).F > 1.2) = 1.2;
            offspring(i).CR = normrnd(population{t}(i).CR, 0.1);
            offspring(i).CR(offspring(i).CR > 1) = 1;
            offspring(i).CR(offspring(i).CR < 0) = 0;
            % Parameter mutation
            if rand() < Algo.Tau
                offspring(i).F = rand() + 0.2;
            end
            if rand() < Algo.Tau
                offspring(i).CR = rand();
            end
            % Select individuals (rank-DE)
            Np = length(population{t});
            Na = length(archive{t});
            x1 = randi(Np);
            while rand() > (Np - rank(x1)) / Np || x1 == i
                x1 = randi(Np);
            end
            x2 = randi(Np);
            while rand() > (Np - rank(x2)) / Np || x2 == i || x2 == x1
                x2 = randi(Np);
            end
            x3 = randi(Np + Na);
            while x3 == i || x3 == x1 || x3 == x2
                x3 = randi(Np + Na);
            end
            xDeci = population{t}(i).Dec;
            xDec1 = population{t}(x1).Dec;
            xDec2 = population{t}(x2).Dec;
            if x3 <= Np
                xDec3 = population{t}(x3).Dec;
            else
                xDec3 = archive{t}(x3 - Np).Dec;
            end
            offspring(i).Dec = xDeci + offspring(i).F * (xDec1 - xDeci) + offspring(i).F * (xDec2 - xDec3);
            offspring(i).Dec = binomialCrossover(offspring(i).Dec, xDeci, offspring(i).CR);
            offspring(i).Dec = clipNormalizedDecisions(offspring(i).Dec);
        end
    end

    function offspring = Transfer(Algo, Prob, population, t, sMap, NeighMat, Bestmu)
        N = Prob.N;
        half = N / 2;
        offspring = population{t};

        % Sample and evaluate the first half before choosing directions.
        for i = 1:half
            offspring(i).Dec = Algo.sampleNeighbor(sMap{t}, NeighMat{t}, Bestmu{t}(i));
            offspring(i).Dec = clipNormalizedDecisions(offspring(i).Dec);
        end
        offspring(1:half) = Algo.Evaluation(offspring(1:half), Prob, t);

        % Use dominance to extrapolate, reflect or resample the second half.
        for i = 1:half
            if all(offspring(i).Obj <= population{t}(i).Obj) && any(offspring(i).Obj < population{t}(i).Obj)
                offspring(i + half).Dec = offspring(i).Dec + rand .* (offspring(i).Dec - population{t}(i).Dec);
            elseif all(offspring(i).Obj >= population{t}(i).Obj) && any(offspring(i).Obj > population{t}(i).Obj)
                offspring(i + half).Dec = 2 .* population{t}(i).Dec - offspring(i).Dec;
            else
                offspring(i + half).Dec = Algo.sampleNeighbor(sMap{t}, NeighMat{t}, Bestmu{t}(i + half));
            end
            offspring(i + half).Dec = clipNormalizedDecisions(offspring(i + half).Dec);
        end
        offspring(1 + half:N) = Algo.Evaluation(offspring(1 + half:N), Prob, t);
    end

    function F = CalHV(Algo, points, bounds, k, nSample)
        % Calculate the hypervolume-based fitness value of each solution

        [N, M] = size(points);
        if M > 2
            % Use the estimated method for three or more objectives
            alpha = zeros(1, N);
            for i = 1:k
                alpha(i) = prod((k - [1:i - 1]) ./ (N - [1:i - 1])) ./ i;
            end
            Fmin = min(points, [], 1);
            S = unifrnd(repmat(Fmin, nSample, 1), repmat(bounds, nSample, 1));
            PdS = false(N, nSample);
            dS = zeros(1, nSample);
            for i = 1:N
                x = sum(repmat(points(i, :), nSample, 1) - S <= 0, 2) == M;
                PdS(i, x) = true;
                dS(x) = dS(x) + 1;
            end
            F = zeros(1, N);
            for i = 1:N
                F(i) = sum(alpha(dS(PdS(i, :))));
            end
            F = F .* prod(bounds - Fmin) / nSample;
        else
            % Use the accurate method for two objectives
            pvec = 1:size(points, 1);
            alpha = zeros(1, k);
            for i = 1:k
                j = 1:i - 1;
                alpha(i) = prod((k - j) ./ (N - j)) ./ i;
            end
            F = Algo.hypesub(N, points, M, bounds, pvec, alpha, k);
        end
    end

    function h = hypesub(Algo, l, A, M, bounds, pvec, alpha, k)
        % The recursive function for the accurate method

        h = zeros(1, l);
        [S, i] = sortrows(A, M);
        pvec = pvec(i);
        for i = 1:size(S, 1)
            if i < size(S, 1)
                extrusion = S(i + 1, M) - S(i, M);
            else
                extrusion = bounds(M) - S(i, M);
            end
            if M == 1
                if i > k
                    break;
                end
                if alpha >= 0
                    h(pvec(1:i)) = h(pvec(1:i)) + extrusion * alpha(i);
                end
            elseif extrusion > 0
                h = h + extrusion * Algo.hypesub(l, S(1:i, :), M - 1, bounds, pvec(1:i), alpha, k);
            end
        end
    end

end

methods (Access = private)
    function decision = sampleNeighbor(~, map, neighbors, unit)
        decisions = map.codebook(neighbors(unit, :) == 1, :);
        decision = mvnrnd(mean(decisions), cov(decisions));
        decision = polynomialMutation(decision, 20);
    end

    function sizes = mapSize(~, Prob)
        side = ceil(sqrt(Prob.N));
        sizes = repmat([side, side], Prob.T, 1);
        rows = Prob.M(:) == 2;
        sizes(rows, :) = repmat([Prob.N, 1], nnz(rows), 1);
    end
end
end
