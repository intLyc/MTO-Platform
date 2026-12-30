function offspring = generateDE44Offspring(algorithm, population, pool)
%GENERATEDE44OFFSPRING Four strategies used by LSHADE44 and VMCH.
% ST 1/2 use current-to-pbest, ST 3/4 use ranked random donors.
[~, order] = sortrows([population.CVs, population.Objs], [1, 2]);
count = length(population);
elite = order(1:max(round(algorithm.P * count), 1));
offspring = reshape(population(1:count), 1, []);

for i = 1:count
    strategy = population(i).ST;
    switch strategy
        case {1, 2}
            offspring(i).Dec = mutateCurrentToPBest(population, pool, i, elite);
        case {3, 4}
            offspring(i).Dec = rankedDonor(population, i);
    end

    switch strategy
        case {1, 3}
            offspring(i).Dec = binomialCrossover(offspring(i).Dec, population(i).Dec, population(i).CR);
        case {2, 4}
            offspring(i).Dec = exponentialCrossover(offspring(i).Dec, population(i).Dec, population(i).CR);
    end
    offspring(i).Dec = clipNormalizedDecisions(offspring(i).Dec);
end
end

function donor = rankedDonor(population, target)
indices = randperm(length(population), 4);
indices(indices == target) = [];
indices = indices(1:3);
[~, order] = sortrows([population(indices).CVs, population(indices).Objs], [1, 2]);
best = indices(order(1));
% Both historical branches subtract third from second. Keep their draw
% before crossover so the next operator sees the same random stream.
rand();
second = indices(order(2));
third = indices(order(3));
donor = population(best).Dec + population(target).F * ...
    (population(second).Dec - population(third).Dec);
end
