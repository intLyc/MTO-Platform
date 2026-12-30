function rank = rankByEpsilon(objectives, violations, epsilon)
%RANKBYEPSILON Treat violations at or below epsilon as feasible before sorting.
violations(violations <= epsilon) = 0;
rank = rankByFeasibility(objectives, violations);
end
