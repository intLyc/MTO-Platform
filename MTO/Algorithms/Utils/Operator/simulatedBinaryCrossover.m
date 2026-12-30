function [child1, child2] = simulatedBinaryCrossover(parent1, parent2, distributionIndex)
%SIMULATEDBINARYCROSSOVER Simulated binary crossover for one pair of decision rows.

dimension = size(parent1, 2);
% Generate beta
u = rand(1, dimension);
beta = zeros(1, dimension);
beta(u <= 0.5) = (2 * u(u <= 0.5)).^(1 / (distributionIndex + 1));
beta(u > 0.5) = (2 * (1 - u(u > 0.5))).^(-1 / (distributionIndex + 1));
beta = beta .* (-1).^randi([0, 1], 1, dimension);
beta(rand(1, dimension) < 0.5) = 1;
% Crossover
child1 = 0.5 * ((1 + beta) .* parent1 + (1 - beta) .* parent2);
child2 = 0.5 * ((1 + beta) .* parent2 + (1 - beta) .* parent1);
end
