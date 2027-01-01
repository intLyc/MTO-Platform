classdef GemNES < Algorithm
% <Many-task> <Single-objective> <None> <Year: 2027>

%------------------------------- Reference --------------------------------
% @InProceedings{Li2027GemNES,
%   author    = {Li, Yanchi and Liu, Jiao and Gong, Wenyin and Gu, Qiong and Han, Honggui and Ong, Yew-Soon},
%   booktitle = {International Conference on Learning Representations},
%   title     = {Consensus Accelerates Evolution: Black-Box Many-Task Optimization via Information-Geometric Consensus},
%   year      = {2027},
%   note      = {Accepted},
%   url       = {https://openreview.net/forum?id=aMg25b6WKq},
% }
%--------------------------------------------------------------------------

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

% For more than maxGroupSize tasks, balanced contiguous task groups are
% formed in arrival order. Each group maintains an independent meta-policy
% and transfers gradients only among its own tasks. MToP evaluation and
% result bookkeeping continue to use the original task indices.

properties (SetAccess = public)
    % --- Hyperparameters ---
    sigma0 = 0.3
    penalty = 0.2
    rhoMax = 0.5
    beta = 0.2
    power = 3

    % --- Encoder & Policy Dimensions ---
    hiddenDim = 8
    latentDim = 4
    policyOutDim = 4

    % --- Meta-update Hyperparameters ---
    Horizon = 2
    metaN = 10
    metaSigma0 = 0.1
    etaMu = 1.0
    etaSigma = 0.1
    warmupFraction = 0.05

    % --- State Variables ---
    all_samples
    isWarmup
    netOutputsPerGen
    outerRewards = []
    figHandle = []
    isRunning = true
    drawFigure = false

    % --- Grouping ---
    maxGroupSize = 100

    % Runtime data exposed for inspection and reproducibility.
    taskGroups = {}
    groupThetaMean = {}
    groupThetaSigma = {}
    groupTaskStates = {}
    groupOuterRewards = {}
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'sigma0', num2str(Algo.sigma0), ...
                'penalty of GS', num2str(Algo.penalty), ...
                'rhoMax', num2str(Algo.rhoMax), ...
                'beta', num2str(Algo.beta), ...
                'Horizon', num2str(Algo.Horizon), ...
                'MetaN', num2str(Algo.metaN), ...
                'hiddenDim', num2str(Algo.hiddenDim), ...
                'latentDim', num2str(Algo.latentDim), ...
                'drawFigure', num2str(Algo.drawFigure), ...
                'Max tasks per group', num2str(Algo.maxGroupSize)};
    end

    function Algo = setParameter(Algo, Parameter)
        i = 1;
        Algo.sigma0 = str2double(Parameter{i}); i = i + 1;
        Algo.penalty = str2double(Parameter{i}); i = i + 1;
        Algo.rhoMax = str2double(Parameter{i}); i = i + 1;
        Algo.beta = str2double(Parameter{i}); i = i + 1;
        Algo.Horizon = str2double(Parameter{i}); i = i + 1;
        Algo.metaN = str2double(Parameter{i}); i = i + 1;
        Algo.hiddenDim = str2double(Parameter{i}); i = i + 1;
        Algo.latentDim = str2double(Parameter{i}); i = i + 1;
        Algo.drawFigure = str2double(Parameter{i}); i = i + 1;
        Algo.maxGroupSize = str2double(Parameter{i});
        Algo.validateGroupSize();
    end

    function run(Algo, Prob)
        Algo.validateGroupSize();
        Algo.taskGroups = Algo.buildTaskGroups(Prob.T);
        Algo.all_samples = cell(1, Prob.T);
        Algo.groupThetaMean = {};
        Algo.groupThetaSigma = {};
        Algo.groupTaskStates = {};
        Algo.groupOuterRewards = {};

        numGroups = numel(Algo.taskGroups);
        Algo.netOutputsPerGen = struct('scale_x', [], 'scale_S', [], ...
            'zeta', [], 'rho', []);
        Algo.outerRewards = [];
        Algo.groupThetaMean = cell(1, numGroups);
        Algo.groupThetaSigma = cell(1, numGroups);
        Algo.groupTaskStates = cell(1, numGroups);
        Algo.groupOuterRewards = cell(1, numGroups);

        % Every group receives its own meta-model and task states.
        for g = 1:numGroups
            [Algo.groupThetaMean{g}, Algo.groupThetaSigma{g}, nParams] = ...
                Algo.initializeMetaModel();
            Algo.groupTaskStates{g} = ...
                Algo.initializeTaskGroup(Prob, Algo.taskGroups{g});
        end

        outerIter = 0;
        Algo.isRunning = Algo.FE < Prob.maxFE;
        if ~Algo.isRunning
            % Initialization evaluates every task once.  Record a valid
            % result even when that already exhausts a very small budget.
            Algo.notTerminated(Prob, Algo.all_samples);
            return;
        end
        while Algo.isRunning
            outerIter = outerIter + 1;
            ZByGroup = cell(1, numGroups);
            thetaByGroup = cell(1, numGroups);
            rewardsByGroup = cell(1, numGroups);
            currentOutputs = zeros(Prob.T, Algo.policyOutDim);

            % Sample every independent meta-policy before evaluating tasks,
            % so all groups start this outer iteration at the same FE point.
            for g = 1:numGroups
                groupProb = Algo.makeGroupProblem(Prob, Algo.taskGroups{g});
                [ZByGroup{g}, thetaByGroup{g}] = ...
                    Algo.sampleMetaPopulation(groupProb, ...
                    Algo.groupThetaMean{g}, Algo.groupThetaSigma{g}, nParams);
                rewardsByGroup{g} = zeros(Algo.Horizon, Algo.metaN);
            end

            for h = 1:Algo.Horizon
                for k = 1:Algo.metaN
                    rawByGroup = cell(1, numGroups);

                    % Phase 1: compute local gradients for every task before
                    % changing any task state, matching one GemNES generation.
                    for g = 1:numGroups
                        taskIds = Algo.taskGroups{g};
                        groupProb = Algo.makeGroupProblem(Prob, taskIds);
                        [rawByGroup{g}, outputs] = Algo.computeGroupUpdates( ...
                            thetaByGroup{g}(:, k), ...
                            Algo.groupTaskStates{g}, groupProb);
                        if k == 1
                            currentOutputs(taskIds, :) = outputs;
                        end
                    end

                    % Phase 2: apply group-local consensus, but finish every
                    % task before reporting one generation to MToP.
                    for g = 1:numGroups
                        taskIds = Algo.taskGroups{g};
                        groupProb = Algo.makeGroupProblem(Prob, taskIds);
                        [batchRewards, states] = Algo.applyGroupUpdates( ...
                            rawByGroup{g}, Algo.groupTaskStates{g}, ...
                            groupProb, Prob, taskIds);
                        Algo.groupTaskStates{g} = states;
                        rewardsByGroup{g}(h, k) = mean(batchRewards);
                    end

                    % MToP must see all tasks updated exactly once per
                    % generation before termination/result bookkeeping.
                    if ~Algo.notTerminated(Prob, Algo.all_samples)
                        Algo.isRunning = false;
                        return;
                    end
                end
            end

            combinedRewards = zeros(1, Algo.metaN);
            for g = 1:numGroups
                rewards = mean(rewardsByGroup{g}, 1);
                Algo.groupOuterRewards{g}(outerIter, 1:Algo.metaN) = rewards;
                [Algo.groupThetaMean{g}, Algo.groupThetaSigma{g}] = ...
                    Algo.metaUpdate(ZByGroup{g}, rewards, ...
                    Algo.groupThetaMean{g}, Algo.groupThetaSigma{g});
                combinedRewards = combinedRewards + ...
                    numel(Algo.taskGroups{g}) / Prob.T * rewards;
            end

            Algo.outerRewards(outerIter, 1:Algo.metaN) = combinedRewards;
            Algo.updateVisData(outerIter, currentOutputs);
        end
    end

    function groups = buildTaskGroups(Algo, taskCount)
        % Balanced contiguous partition with no group larger than the cap.
        Algo.validateGroupSize();
        validateattributes(taskCount, {'numeric'}, ...
            {'scalar', 'integer', 'positive', 'finite'});
        groupCount = ceil(taskCount / Algo.maxGroupSize);
        edges = floor((0:groupCount) * taskCount / groupCount);
        groups = cell(1, groupCount);
        for g = 1:groupCount
            groups{g} = edges(g) + 1:edges(g + 1);
        end
    end

    function validateGroupSize(Algo)
        validateattributes(Algo.maxGroupSize, {'numeric'}, ...
            {'scalar', 'integer', 'positive', 'finite'}, ...
            class(Algo), 'maxGroupSize');
    end

    function [thetaMean, thetaSigma, nParams] = initializeMetaModel(Algo)
        % Same Xavier initialization as one standalone GemNES instance.
        dVIn = 2;
        hidden = Algo.hiddenDim;
        latent = Algo.latentDim;
        dPIn = latent + 2;

        nV = (dVIn * hidden + hidden) + (hidden * latent + latent);
        nP = (dPIn * hidden + hidden) + (hidden * hidden + hidden) + ...
            (Algo.policyOutDim * hidden + Algo.policyOutDim);
        nParams = nV + nP;

        limitV1 = sqrt(6 / (dVIn + hidden));
        W1 = rand(hidden, dVIn) * 2 * limitV1 - limitV1;
        b1 = zeros(hidden, 1);
        limitV2 = sqrt(6 / (hidden + latent));
        W2 = rand(latent, hidden) * 2 * limitV2 - limitV2;
        b2 = zeros(latent, 1);
        limitP1 = sqrt(6 / (dPIn + hidden));
        W3 = rand(hidden, dPIn) * 2 * limitP1 - limitP1;
        b3 = zeros(hidden, 1);
        limitP2 = sqrt(6 / (hidden + hidden));
        W4 = rand(hidden, hidden) * 2 * limitP2 - limitP2;
        b4 = zeros(hidden, 1);
        limitP3 = sqrt(6 / (hidden + Algo.policyOutDim));
        W5 = rand(Algo.policyOutDim, hidden) * 2 * limitP3 - limitP3;
        b5 = zeros(Algo.policyOutDim, 1);

        thetaMean = [W1(:); b1; W2(:); b2; W3(:); b3; ...
                W4(:); b4; W5(:); b5];
        thetaSigma = Algo.metaSigma0 * ones(nParams, 1);
    end

    function states = initializeTaskGroup(Algo, Prob, taskIds)
        states = repmat(struct('x', [], 'S', [], 'prevMean', [], ...
            'prevRank', [], 'prevZ', [], 'prevObjs', [], ...
            'emaMean', [], 'emaVar', [], 'lastSample', []), ...
            1, numel(taskIds));
        for localTask = 1:numel(taskIds)
            globalTask = taskIds(localTask);
            states(localTask).x = initESMean(Prob, globalTask)';
            Algo.Mean{globalTask} = states(localTask).x';
            states(localTask).S = Algo.sigma0 * ...
                initESSigmaScale(Prob, globalTask) * ...
                ones(Prob.D(globalTask), 1);
            [~, states(localTask)] = Algo.evaluateNewPopulation( ...
                states(localTask), Prob, globalTask);
            Algo.all_samples{globalTask} = states(localTask).lastSample;
        end
    end

    function groupProb = makeGroupProblem(~, Prob, taskIds)
        groupProb = struct('T', numel(taskIds), 'D', Prob.D(taskIds), ...
            'maxFE', Prob.maxFE);
    end

    function [rawUpdates, outputs] = computeGroupUpdates( ...
            Algo, theta, states, groupProb)
        groupSize = groupProb.T;
        rawUpdates = repmat(struct('Gx', [], 'GS', [], ...
            'etax', [], 'etaS', [], 'rho', [], 'out', []), ...
            1, groupSize);
        outputs = zeros(groupSize, Algo.policyOutDim);
        for localTask = 1:groupSize
            rawUpdates(localTask) = Algo.computeNaturalGradient( ...
                theta, groupProb, localTask, states(localTask));
            outputs(localTask, :) = rawUpdates(localTask).out';
        end
    end

    function [batchRewards, states] = applyGroupUpdates( ...
            Algo, rawUpdates, states, groupProb, Prob, taskIds)
        groupSize = groupProb.T;
        batchRewards = zeros(1, groupSize);
        for localTask = 1:groupSize
            globalTask = taskIds(localTask);
            [finalGx, finalGS] = Algo.computeConsensusGradient( ...
                groupProb, rawUpdates, localTask, groupSize);
            [batchRewards(localTask), states(localTask)] = ...
                Algo.updateTaskState(states(localTask), ...
                rawUpdates(localTask), finalGx, finalGS, ...
                Prob, globalTask);
            Algo.all_samples{globalTask} = states(localTask).lastSample;
        end
    end

    function [Z, Theta] = sampleMetaPopulation( ...
            Algo, Prob, thetaMean, thetaSigma, nParams)
        Algo.isWarmup = Algo.FE < Prob.maxFE * Algo.warmupFraction;
        if Algo.isWarmup
            Z = zeros(nParams, Algo.metaN);
        else
            ZHalf = randn(nParams, ceil(Algo.metaN / 2));
            Z = [ZHalf, -ZHalf(:, 1:floor(Algo.metaN / 2))];
        end
        Theta = thetaMean + thetaSigma .* Z;
    end

    function [mu, sigma] = metaUpdate(Algo, Z, rewards, mu, sigma)
        if Algo.isWarmup
            return;
        end
        [~, order] = sort(rewards, 'descend');
        shape = max(0.0, log(Algo.metaN / 2 + 1) - log(1:Algo.metaN));
        weights = zeros(1, Algo.metaN);
        weights(order) = shape / sum(shape) - 1 / Algo.metaN;
        mu = mu + Algo.etaMu * (Z * weights') .* sigma;
        sigma = sigma .* exp(0.5 * Algo.etaSigma * ...
            ((Z.^2 - 1) * weights'));
    end

    function res = computeNaturalGradient(Algo, theta, Prob, taskId, state)
        dimension = Prob.D(taskId);
        [Encoder, Policy] = Algo.unpackTheta(theta);

        Z = state.prevZ;
        [~, order] = sort(state.prevObjs);
        ranks = zeros(1, length(order));
        ranks(order) = (1:length(order)) / length(order);

        sampleMeans = sum(Z, 1) / sqrt(dimension);
        points = [sampleMeans; ranks];
        hiddenPoints = tanh(Encoder.W1 * points + Encoder.b1);
        latent = max(hiddenPoints, [], 2);
        latent = tanh(Encoder.W2 * latent + Encoder.b2);

        generationProgress = Algo.FE / Prob.maxFE;
        normalizedTaskIndex = taskId / Prob.T;
        policyInput = [latent; generationProgress; normalizedTaskIndex];
        hidden1 = tanh(Policy.W1 * policyInput + Policy.b1);
        hidden2 = tanh(Policy.W2 * hidden1 + Policy.b2);
        output = tanh(Policy.W3 * hidden2 + Policy.b3).^Algo.power;

        scaleX = exp(output(1));
        scaleS = exp(output(2));
        zeta = exp(output(3));
        output(4) = output(4) + 0.01;
        rho = max(0, Algo.rhoMax * output(4));

        if ~isempty(state.prevRank)
            previousPopulationSize = length(state.prevRank);
            shape = log(previousPopulationSize + 1) - ...
                log(1:previousPopulationSize);
            shape = shape.^zeta;
            shape = shape / sum(shape);
            shape = max(0.0, shape - median(shape));
            shape = shape / sum(shape) - 1 / previousPopulationSize;

            weights = zeros(1, previousPopulationSize);
            weights(state.prevRank) = shape;
            gradientX = state.prevZ * weights';
            gradientS = (state.prevZ.^2 - 1) * weights';
        else
            gradientX = zeros(dimension, 1);
            gradientS = zeros(dimension, 1);
        end

        baseEtaS = (3 + log(dimension)) / (5 * sqrt(dimension));
        res.Gx = gradientX;
        res.GS = gradientS;
        res.etax = scaleX;
        res.etaS = baseEtaS * scaleS;
        res.rho = rho;
        res.out = [scaleX; scaleS; zeta; rho];
    end

    function [finalGx, finalGS] = computeConsensusGradient( ...
            Algo, ~, rawUpdates, taskId, taskCount)
        ownGx = rawUpdates(taskId).Gx;
        ownGS = rawUpdates(taskId).GS;
        rho = rawUpdates(taskId).rho;
        dimension = length(ownGx);

        allGx = zeros(dimension, taskCount);
        allGS = zeros(dimension, taskCount);
        hasDimension = false(dimension, taskCount);
        taskDimensions = arrayfun(@(update) length(update.Gx), rawUpdates);

        for sourceId = 1:taskCount
            effectiveDimension = min(taskDimensions(sourceId), dimension);
            if effectiveDimension > 0
                allGx(1:effectiveDimension, sourceId) = ...
                    rawUpdates(sourceId).Gx(1:effectiveDimension);
                allGS(1:effectiveDimension, sourceId) = ...
                    rawUpdates(sourceId).GS(1:effectiveDimension);
                hasDimension(1:effectiveDimension, sourceId) = true;
            end
        end

        similarities = -inf(1, taskCount);
        for sourceId = 1:taskCount
            if taskId == sourceId
                continue;
            end
            sharedDimension = min(dimension, taskDimensions(sourceId));
            ownSharedGx = ownGx(1:sharedDimension);
            sourceGx = rawUpdates(sourceId).Gx(1:sharedDimension);
            similarityX = (ownSharedGx' * sourceGx) / ...
                ((norm(ownSharedGx) +1e-10) * ...
                (norm(sourceGx) +1e-10));

            ownSharedGS = ownGS(1:sharedDimension);
            sourceGS = rawUpdates(sourceId).GS(1:sharedDimension);
            similarityS = (ownSharedGS' * sourceGS) / ...
                ((norm(ownSharedGS) +1e-10) * ...
                (norm(sourceGS) +1e-10));
            similarities(sourceId) = (similarityX + similarityS) / 2;
        end

        similarities(similarities < 1e-2) = -inf;
        baseWeights = exp(similarities);
        baseWeights(taskId) = 0;
        baseWeights(isinf(similarities)) = 0;

        if sum(baseWeights) < 1e-10
            finalGx = ownGx;
            finalGS = ownGS;
            return;
        end

        weightGrid = repmat(baseWeights, dimension, 1) .* hasDimension;
        weightSums = sum(weightGrid, 2);
        validDimensions = weightSums > 1e-12;
        consensusGx = ownGx;
        consensusGS = ownGS;

        if any(validDimensions)
            normalizedWeights = zeros(dimension, taskCount);
            normalizedWeights(validDimensions, :) = ...
                weightGrid(validDimensions, :) ./ ...
                weightSums(validDimensions);
            weightedGx = sum(normalizedWeights .* allGx, 2);
            weightedGS = sum(normalizedWeights .* allGS, 2);
            consensusGx(validDimensions) = weightedGx(validDimensions);
            consensusGS(validDimensions) = weightedGS(validDimensions);
        end

        finalGx = ownGx + rho * consensusGx;
        magnitudeX = mean(abs(consensusGx));
        magnitudeS = mean(abs(consensusGS));
        scaleFactor = (magnitudeS +1e-8) / (magnitudeX +1e-8);
        penaltyValue = Algo.penalty;
        if dimension > 1000 && penaltyValue < 1.0
            penaltyValue = 1.0;
        end
        scaledPenalty = penaltyValue * scaleFactor * abs(consensusGx);
        finalGS = ownGS + rho * (consensusGS - scaledPenalty);
    end

    function [reward, state] = updateTaskState( ...
            Algo, state, updates, gradientX, gradientS, Prob, taskId)
        state.x = state.x + updates.etax * (state.S .* gradientX);
        Algo.Mean{taskId} = state.x';
        state.S = state.S .* exp(0.5 * updates.etaS * gradientS);
        [reward, state] = Algo.evaluateNewPopulation(state, Prob, taskId);
    end

    function [reward, state] = evaluateNewPopulation(Algo, state, Prob, taskId)
        dimension = Prob.D(taskId);
        populationSize = Prob.N;
        halfSamples = randn(dimension, ceil(populationSize / 2));
        perturbations = [halfSamples, -halfSamples(:, 1:floor(populationSize / 2))];
        candidatePoints = state.x + state.S .* perturbations;

        sample = repmat(Individual(), 1, populationSize);
        for individualId = 1:populationSize
            sample(individualId).Dec = candidatePoints(:, individualId)';
        end
        sample = Algo.Evaluation(sample, Prob, taskId);

        objectives = [sample.Objs];
        currentMean = mean(objectives);
        if isempty(state.prevMean)
            reward = 0;
            state.emaMean = currentMean;
            state.emaVar = std(objectives).^2 +1e-8;
        else
            delta = state.emaMean - currentMean;
            noiseStandardDeviation = sqrt(state.emaVar);
            reward = tanh(delta / (noiseStandardDeviation +1e-8));
            state.emaVar = (1 - Algo.beta) * state.emaVar + ...
                Algo.beta * (std(objectives).^2 +1e-8);
            state.emaMean = (1 - Algo.beta) * state.emaMean + ...
                Algo.beta * currentMean;
        end

        state.prevMean = currentMean;
        state.prevObjs = objectives;
        state.prevRank = RankWithBoundaryHandling(sample, Prob);
        state.prevZ = perturbations;
        state.lastSample = sample;
    end

    function [Encoder, Policy] = unpackTheta(Algo, theta)
        encoderInputDimension = 2;
        hidden = Algo.hiddenDim;
        latent = Algo.latentDim;
        index = 0;

        Encoder.W1 = reshape(theta(index + 1:index + ...
            hidden * encoderInputDimension), ...
            [hidden, encoderInputDimension]);
        index = index + hidden * encoderInputDimension;
        Encoder.b1 = theta(index + 1:index + hidden);
        index = index + hidden;
        Encoder.W2 = reshape(theta(index + 1:index + latent * hidden), ...
            [latent, hidden]);
        index = index + latent * hidden;
        Encoder.b2 = theta(index + 1:index + latent);
        index = index + latent;

        policyInputDimension = latent + 2;
        outputDimension = Algo.policyOutDim;
        Policy.W1 = reshape(theta(index + 1:index + ...
            hidden * policyInputDimension), ...
            [hidden, policyInputDimension]);
        index = index + hidden * policyInputDimension;
        Policy.b1 = theta(index + 1:index + hidden);
        index = index + hidden;
        Policy.W2 = reshape(theta(index + 1:index + hidden * hidden), ...
            [hidden, hidden]);
        index = index + hidden * hidden;
        Policy.b2 = theta(index + 1:index + hidden);
        index = index + hidden;
        Policy.W3 = reshape(theta(index + 1:index + ...
            outputDimension * hidden), [outputDimension, hidden]);
        index = index + outputDimension * hidden;
        Policy.b3 = theta(index + 1:index + outputDimension);
    end

    function updateVisData(Algo, outerIteration, currentOutputs)
        Algo.netOutputsPerGen.scale_x(outerIteration, :) = currentOutputs(:, 1);
        Algo.netOutputsPerGen.scale_S(outerIteration, :) = currentOutputs(:, 2);
        Algo.netOutputsPerGen.zeta(outerIteration, :) = currentOutputs(:, 3);
        Algo.netOutputsPerGen.rho(outerIteration, :) = currentOutputs(:, 4);
        if Algo.drawFigure
            Algo.drawNetOutputs(outerIteration);
        end
    end

    function drawNetOutputs(Algo, currentIteration)
        if isempty(Algo.figHandle) || ~isvalid(Algo.figHandle)
            Algo.figHandle = figure('Name', 'GemNES-X Training Monitor', ...
                'NumberTitle', 'off', 'Color', 'w', ...
                'Position', [100, 100, 800, 900]);
        end
        if ~isvalid(Algo.figHandle)
            return;
        end

        set(0, 'CurrentFigure', Algo.figHandle);
        plotIndex = 1:size(Algo.outerRewards, 1);
        subplot(3, 2, [1, 2]);
        hold off;
        rewardData = Algo.outerRewards(plotIndex, :);
        fill([plotIndex, fliplr(plotIndex)], ...
            [max(rewardData, [], 2)', ...
                fliplr(min(rewardData, [], 2)')], ...
            [0.2, 0.2, 0.2], 'FaceAlpha', 0.15, ...
            'EdgeColor', 'none');
        hold on;
        plot(plotIndex, mean(rewardData, 2), 'k-', 'LineWidth', 1.5);
        title('Meta Reward');
        grid on;
        xlim([1, max(10, currentIteration)]);

        fields = {'scale_x', 'scale_S', 'zeta', 'rho'};
        titles = {'Scale X', 'Scale S', 'Zeta', 'Rho'};
        colors = [0, 0.447, 0.741; 0.85, 0.325, 0.098; ...
                0.466, 0.674, 0.188; 0.494, 0.184, 0.556];
        for outputId = 1:4
            subplot(3, 2, outputId + 2);
            hold off;
            data = Algo.netOutputsPerGen.(fields{outputId})(plotIndex, :);
            fill([plotIndex, fliplr(plotIndex)], ...
                [max(data, [], 2)', fliplr(min(data, [], 2)')], ...
                colors(outputId, :), 'FaceAlpha', 0.2, ...
                'EdgeColor', 'none');
            hold on;
            plot(plotIndex, mean(data, 2), ...
                'Color', colors(outputId, :), 'LineWidth', 1.5);
            title(titles{outputId});
            grid on;
            xlim([1, max(10, currentIteration)]);
        end
        drawnow limitrate;
    end
end
end
