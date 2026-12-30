function trial = binomialCrossover(trial, parent, crossoverRate)
%BINOMIALCROSSOVER Copy parent entries into each donor row, retaining at least one donor entry.
[count, dimension] = size(trial);
% Generate Mask
replaceMask = rand(count, dimension) > crossoverRate;
% Each row keeps at least one donor coordinate.
forcedColumn = randi(dimension, count, 1);
forced = (1:count)' + (forcedColumn - 1) * count;
replaceMask(forced) = false;
% Perform Crossover
trial(replaceMask) = parent(replaceMask);
end
