classdef AMaTDE < StreamAlgorithm
% <Multi-task/Many-task> <Single-objective> <None/Constrained> <Stream> <Year: 2020>
% Author AMTO baseline adapted to StreamAlgorithm; all evaluations count.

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
% Copyright (c) 2022 Yanchi Li. You are free to use the MTO-Platform for
% research purposes. All publications which use this platform or any code
% in the platform should acknowledge the use of "MTO-Platform" and cite
% or footnote "https://github.com/intLyc/MTO-Platform"
%--------------------------------------------------------------------------

%------------------------------- Reference --------------------------------
% @Article{Han2026KR_AMTEA,
%   title      = {Multitense Knowledge Transfer for Asynchronous Multitasking Optimization},
%   author     = {Han, Honggui and Zhao, Ben and Wu, Xiaolong and Li, Xin},
%   journal    = {IEEE Transactions on Systems, Man, and Cybernetics: Systems},
%   year       = {2026},
%   volume     = {56},
%   number     = {5},
%   pages      = {3370--3383},
%   doi        = {10.1109/TSMC.2026.3658328},
% }
%--------------------------------------------------------------------------

properties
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

end

methods (Access = protected)
    function onEvent(Algo, Prob, event, tasks) %#ok<INUSD>
        if ~strcmp(event, 'start'), return; end
        assert(Prob.N >= 4, 'Stream population algorithms require N >= 4.');
        Algo.Shared.Ready = false(1, Prob.T);
        Algo.Shared.Possibility = zeros(Prob.T); Algo.Shared.Reward = ones(Prob.T);
        Algo.Shared.Archive = cell(1, Prob.T);
    end

    function step(Algo, Prob, active)
        t = active(1);
        if ~Algo.Shared.Ready(t)
            if StreamInitializePopulation(Algo, Prob, t, @Individual_DE, true)
                % Build the archive after initialization so similarity uses evaluated individuals.
                for i = 1:Prob.N
                    Algo.Shared.Archive = Algo.putarchive(Algo.Shared.Archive, t, Algo.Population{t}(i), Prob.N);
                end
            end
            return;
        end
        % Generate candidates only for a new batch; resume existing candidates after arrival events.
        s = Algo.State{t};
        if isempty(s.Batch)
            donors = sort(active(active ~= t & Algo.Shared.Ready(active)));
            [s.Batch, s.Context] = Algo.makeBatch(Prob, t, donors);
            s.Offset = 0; s.Context.Improved = false;
        end
        % Apply selection once the batch finishes, preserving update rules across arrival events.
        [s, complete] = StreamEvaluateBatch(Algo, Prob, t, s);
        if complete
            Algo.acceptBatch(Prob, t, s.Batch(1:s.Offset), s.Context);
            s.Batch = []; s.Offset = 0;
        end
        Algo.State{t} = s;
    end

    function [batch, context] = makeBatch(Algo, Prob, t, donors)
        context = struct('Source', 0);
        if rand > Algo.Alpha || isempty(donors)
            for i = 1:Prob.N
                Algo.Population{t}(i).F = Algo.LF + (Algo.UF - Algo.LF) * rand;
                Algo.Population{t}(i).CR = Algo.LCR + (Algo.UCR - Algo.LCR) * rand;
            end
            batch = Algo.Generation(Algo.Population{t});
        else
            [source, Algo.Shared.Possibility] = Algo.adaptivechoose(t, Prob.T, ...
                Algo.Shared.Archive, Algo.Shared.Reward, Algo.Shared.Possibility, Prob.D, Prob);
            context.Source = source; batch = Algo.Population{t};
            for i = 1:Prob.N
                cr = Algo.LCR + (Algo.UCR - Algo.LCR) * rand;
                r = randi(numel(Algo.Population{source}));
                batch(i).Dec = binomialCrossover(batch(i).Dec, Algo.Population{source}(r).Dec, cr);
            end
        end
    end
    function acceptBatch(Algo, Prob, t, batch, context)
        n = numel(batch);
        Algo.Population{t}(1:n) = replacePairwise(Algo.Population{t}(1:n), batch);
        % Reward the source if any evaluation in the transfer batch improves the task best.
        if context.Source > 0
            if context.Improved, factor = 1 / Algo.Shrink; else, factor = Algo.Shrink; end
            Algo.Shared.Reward(t, context.Source) = Algo.Shared.Reward(t, context.Source) * factor;
        end
        for i = 1:Prob.N
            if rand < Algo.ArcUpdate
                Algo.Shared.Archive = Algo.putarchive(Algo.Shared.Archive, t, Algo.Population{t}(i), Prob.N);
            end
        end
    end
end

methods
    function offspring = Generation(Algo, population)
        for i = 1:length(population)
            offspring(i) = population(i);
            A = randperm(length(population), 4);
            A(A == i) = []; x1 = A(1); x2 = A(2); x3 = A(3);
            % Move the current individual toward a random peer, preserving the author's random draws.
            x1 = i; x3 = i;
            offspring(i).Dec = population(x1).Dec + population(i).F * (population(x2).Dec - population(x3).Dec);
            offspring(i).Dec = binomialCrossover(offspring(i).Dec, population(i).Dec, population(i).CR);

            rand_Dec = rand(1, length(offspring(i).Dec));
            offspring(i).Dec(offspring(i).Dec > 1) = rand_Dec(offspring(i).Dec > 1);
            offspring(i).Dec(offspring(i).Dec < 0) = rand_Dec(offspring(i).Dec < 0);
        end
    end

    function [num, possibility] = adaptivechoose(Algo, task_idx, T, archive, reward, possibility, Dim, Prob)
        similarity = Algo.calSIM(task_idx, T, archive, Dim, Prob);
        total = 0;
        for source = 1:T
            if source == task_idx, continue; end
            if ~Algo.Shared.Ready(source) || Algo.Completed(source)
                possibility(task_idx, source) = 0;
                continue;
            end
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

    function similarity = calSIM(Algo, task_idx, T, archive, Dim, Prob)
        targetFactor = [];
        for source = 1:T
            if ~Algo.Shared.Ready(source) || Algo.Completed(source)
                similarity(source, 1) = 0;
            elseif task_idx ~= source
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
if all(isnan(sourceCov), 'all') && ~isempty(sourceCov)
    sourceInv = 0.001;
else
    sourceInv = pinv(sourceCov);
end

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
