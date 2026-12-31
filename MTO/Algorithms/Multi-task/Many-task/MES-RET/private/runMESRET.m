function runMESRET(algorithm, problem)
%RUNMESRET Alternate self-evolution and reward-weighted task updates.
% The algorithm instance owns the covariance model and transfer schedule.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

CMA = algorithm.InitCMA(problem, problem.N);
while algorithm.notTerminated(problem, CMA.sample)
    for t = 1:problem.T
        if CMA.StopFlag(t), continue; end
        CMA = evolveTask(algorithm, problem, CMA, t);
    end

    if rand() < 1 - algorithm.FE / problem.maxFE
        reward = algorithm.ComputeRewardFit(problem, CMA);
    else
        reward = algorithm.ComputeRewardDiv(problem, CMA);
    end
    CMA = aggregateKnowledge(CMA, reward, max(problem.D));

    % A stopped task still consumes its draw. Do not resample it.
    for draw = 1:problem.T
        t = RouletteSelection(reward);
        if CMA.StopFlag(t), continue; end
        CMA = evolveTask(algorithm, problem, CMA, t);
    end
    CMA = algorithm.CheckStop(problem, CMA);
end
end

function CMA = evolveTask(algorithm, problem, CMA, t)
CMA.PreviousPara{t} = algorithm.SavePara(CMA, t);
CMA = algorithm.SamplingAndTransfer(problem, CMA, t);
CMA = algorithm.ParameterUpdate(problem, CMA, t);
end

function CMA = aggregateKnowledge(CMA, reward, dimension)
% Each row below represents a coordinate. Keep tasks in their original order.
active = ~CMA.StopFlag;
scores = reward(active);
weights = scores ./ sum(scores);

% Normalize again only for coordinates missing some active tasks.
ratios = CMA.std_ratio(active, :)';
decisions = CMA.mdec_matrix(active, :)';
present = ~isnan(ratios) & ~isnan(decisions);
complete = all(present, 2) & any(active);
for j = 1:dimension
    if complete(j)
        CMA.agg_std_ratio(j) = sum(weights .* ratios(j, :));
        CMA.agg_mdec(j) = sum(weights .* decisions(j, :));
    elseif ~any(present(j, :))
        CMA.agg_std_ratio(j) = NaN;
        CMA.agg_mdec(j) = NaN;
    else
        valid = present(j, :);
        localWeights = scores(valid) ./ sum(scores(valid));
        CMA.agg_std_ratio(j) = sum(localWeights .* ratios(j, valid));
        CMA.agg_mdec(j) = sum(localWeights .* decisions(j, valid));
    end
end
CMA.agg_sigma_ratio = sum(weights .* CMA.sigma_ratio(active)');
end
