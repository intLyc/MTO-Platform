function decisions = polynomialMutation(decisions, distributionIndex, probability)
%POLYNOMIALMUTATION Mutate a decision row with default probability 1 / number of variables.

dimension = size(decisions, 2);

if nargin < 3
    probability = 1 / dimension;
end

% Generate Mutation Mask
mask = rand(size(decisions)) < probability;
if ~any(mask), return; end

% Perform Mutation
selected = decisions(mask);
% Calculate delta
u = rand(size(selected));
delta = zeros(size(selected));
lower = u <= 0.5;
if any(lower)
    lowerTerm = 2 * u(lower) + (1 - 2 * u(lower)) .* (1 - selected(lower)).^(distributionIndex + 1);
    delta(lower) = lowerTerm.^(1 / (distributionIndex + 1)) - 1;
end
upper = ~lower;
if any(upper)
    upperTerm = 2 * (1 - u(upper)) + 2 * (u(upper) - 0.5) .* selected(upper).^(distributionIndex + 1);
    delta(upper) = 1 - upperTerm.^(1 / (distributionIndex + 1));
end
% Update Dec
decisions(mask) = decisions(mask) + delta;
end
