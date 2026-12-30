function [inj_solution] = mDA(curr_pop, his_pop, his_bestSolution)
%MDA Deprecated. Use mapEliteDecisions instead.
% This 1.x entry point will be removed in a future release.
% See also mapEliteDecisions.
[inj_solution] = mapEliteDecisions(curr_pop, his_pop, his_bestSolution);
end
