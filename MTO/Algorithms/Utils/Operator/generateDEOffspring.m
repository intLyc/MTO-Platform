function offspring = generateDEOffspring(population)
%GENERATEDEOFFSPRING DE/rand/1/bin with per-individual F and CR.
% Sample four indices before excluding the parent. Always draw the entire
% reset vector so a feasible trial consumes the same random numbers.
count = length(population);
offspring = reshape(population(1:count), 1, []);
for i = 1:count
    donors = randperm(count, 4);
    donors(donors == i) = [];
    offspring(i).Dec = population(donors(1)).Dec + population(i).F * ...
        (population(donors(2)).Dec - population(donors(3)).Dec);
    offspring(i).Dec = binomialCrossover(offspring(i).Dec, population(i).Dec, population(i).CR);
    resetValues = rand(1, length(offspring(i).Dec));
    offspring(i).Dec = BoundaryRandomReset(offspring(i).Dec, resetValues);
end
end
