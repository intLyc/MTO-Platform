function [population, replace] = Selection_Tournament(population, offspring, Ep)
%SELECTION_TOURNAMENT Deprecated. Use replacePairwise instead.
% This 1.x entry point will be removed in a future release.
% See also replacePairwise.
if nargin < 3
    [population, replace] = replacePairwise(population, offspring);
else
    [population, replace] = replacePairwise(population, offspring, Ep);
end
end
