function [weights, counts, widths] = moeadWeights(problem, useNeighbors)
%MOEADWEIGHTS Size neighborhoods from the actual lattice, not requested N.
weights = cell(1, problem.T);
counts = cell(1, problem.T);
widths = cell(1, problem.T);
for t = 1:problem.T
    [weights{t}, counts{t}] = generateUniformPoints(problem.N, problem.M(t));
    widths{t} = ceil(counts{t} / 10);
end
if useNeighbors && any([widths{:}] < 2) && problem.maxFE > sum([counts{:}])
    error('MToP:PopulationSize', 'MOEA/D needs at least 11 weight vectors for two neighbors. Increase N.');
end
end
