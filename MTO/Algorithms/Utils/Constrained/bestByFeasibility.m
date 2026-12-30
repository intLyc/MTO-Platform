function [minObj, minCV, index] = bestByFeasibility(objectives, violations, epsilon)
%BESTBYFEASIBILITY Minimize the objective among entries at the smallest violation.
if nargin < 3, epsilon = 0; end

% Apply epsilon-constraint handling
violations(violations <= epsilon) = 0;

% Identify the minimum constraint violation level
minCV = min(violations);

% infinity masking:
% Assign Inf to objectives of individuals that do not satisfy the minCV.
% This avoids the overhead of 'find' and index mapping.
eligible = objectives;
eligible(violations > minCV) = inf;

% Select the best individual (Lexicographic selection)
[minObj, index] = min(eligible);
end
