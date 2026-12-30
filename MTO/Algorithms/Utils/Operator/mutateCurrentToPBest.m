function donor = mutateCurrentToPBest(population, pool, target, elite)
%MUTATECURRENTTOPBEST Draw a p-best and two distinct difference vectors.
% pool starts with the population and may also contain archived parents.
best = elite(randi(length(elite)));
first = randi(length(population));
while first == target || first == best
    first = randi(length(population));
end
second = randi(length(pool));
while second == target || second == first || second == best
    second = randi(length(pool));
end

donor = population(target).Dec + ...
    population(target).F * (population(best).Dec - population(target).Dec) + ...
    population(target).F * (population(first).Dec - pool(second).Dec);
end
