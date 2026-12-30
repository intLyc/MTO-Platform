function trial = exponentialCrossover(trial, parent, crossoverRate)
%EXPONENTIALCROSSOVER Copy a cyclic donor segment, using the same columns for all rows.

[~, dimension] = size(trial);
% Randomly select starting point
start = randi(dimension);
% Generate random numbers to determine length of crossover
draws = rand(1, dimension - 1);
firstFailure = find(draws >= crossoverRate, 1);

% Determine length of crossover segment
if isempty(firstFailure)
    width = dimension;
else
    width = 1 + (firstFailure - 1);
end

% Determine indices to be replaced
offsets = 0:(width - 1);
indices = mod((start - 1) + offsets, dimension) + 1;
crossed = parent;
% Perform Crossover
crossed(:, indices) = trial(:, indices);
trial = crossed;
end
