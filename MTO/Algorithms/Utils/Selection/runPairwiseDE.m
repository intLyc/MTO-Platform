function runPairwiseDE(algorithm, problem, population)
%RUNPAIRWISEDE Shared one-to-one replacement loop for DE and jDE variants.
% Leave generation and evaluation on the instance so overrides still run.
while algorithm.notTerminated(problem, population)
    for t = 1:problem.T
        trials = algorithm.Generation(population{t});
        trials = algorithm.Evaluation(trials, problem, t);
        population{t} = replacePairwise(population{t}, trials);
    end
end
end
