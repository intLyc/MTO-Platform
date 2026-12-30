function [OffDec1, OffDec2] = GA_Crossover(ParDec1, ParDec2, mu)
%GA_CROSSOVER Deprecated. Use simulatedBinaryCrossover instead.
% This 1.x entry point will be removed in a future release.
% See also simulatedBinaryCrossover.
[OffDec1, OffDec2] = simulatedBinaryCrossover(ParDec1, ParDec2, mu);
end
