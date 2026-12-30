function offspring = generatePBestOffspring(algorithm, population, pool)
%GENERATEPBESTOFFSPRING Current-to-pbest/bin with midpoint boundary repair.
[~, order] = sortrows([population.CVs, population.Objs], [1, 2]);
count = length(population);
elite = order(1:max(round(algorithm.P * count), 1));
offspring = reshape(population(1:count), 1, []);
for i = 1:count
    offspring(i).Dec = mutateCurrentToPBest(population, pool, i, elite);
    offspring(i).Dec = binomialCrossover(offspring(i).Dec, population(i).Dec, population(i).CR);
    offspring(i).Dec = BoundaryMidpoint(offspring(i).Dec, population(i).Dec);
end
end
