function Dec = GA_Mutation(Dec, mu, prob_m)
%GA_MUTATION Deprecated. Use polynomialMutation instead.
% This 1.x entry point will be removed in a future release.
% See also polynomialMutation.
if nargin < 3
    Dec = polynomialMutation(Dec, mu);
else
    Dec = polynomialMutation(Dec, mu, prob_m);
end
end
