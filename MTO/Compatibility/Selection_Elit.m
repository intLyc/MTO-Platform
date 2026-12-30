function [population, rank] = Selection_Elit(population, offspring, Ep)
%SELECTION_ELIT Deprecated. Use selectEliteSurvivors instead.
% This 1.x entry point will be removed in a future release.
% See also selectEliteSurvivors.
if nargin < 3
    [population, rank] = selectEliteSurvivors(population, offspring);
else
    [population, rank] = selectEliteSurvivors(population, offspring, Ep);
end
end
