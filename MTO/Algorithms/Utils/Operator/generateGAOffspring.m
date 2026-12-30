function offspring = generateGAOffspring(population, muC, muM, order)
%GENERATEGAOFFSPRING Pair, cross, mutate and clip without evaluating.
% An explicit order lets the caller decide whether to draw a permutation.
% With an odd population the middle parent participates twice, producing
% one extra child as in the original generation methods.
count = length(population);
if nargin < 4, order = 1:count; end
order = order(:).';
pairs = 1:ceil(count / 2);
parents = [order(pairs); order(pairs + fix(count / 2))];
offspring = reshape(population(parents(:)), 1, []);
for k = 1:2:numel(offspring)
    [offspring(k).Dec, offspring(k+1).Dec] = simulatedBinaryCrossover( ...
        offspring(k).Dec, offspring(k+1).Dec, muC);
    offspring(k).Dec = polynomialMutation(offspring(k).Dec, muM);
    offspring(k+1).Dec = polynomialMutation(offspring(k+1).Dec, muM);
    offspring(k).Dec = clipNormalizedDecisions(offspring(k).Dec);
    offspring(k+1).Dec = clipNormalizedDecisions(offspring(k+1).Dec);
end
end
