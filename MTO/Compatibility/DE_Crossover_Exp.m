function OffDec = DE_Crossover_Exp(OffDec, ParDec, CR)
%DE_CROSSOVER_EXP Deprecated. Use exponentialCrossover instead.
% This 1.x entry point will be removed in a future release.
% See also exponentialCrossover.
OffDec = exponentialCrossover(OffDec, ParDec, CR);
end
