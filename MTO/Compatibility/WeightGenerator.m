function weights = WeightGenerator(popsize, conV, objF, X, CorIndex, diversityDerta, stage)
%WEIGHTGENERATOR Deprecated. Use generateConstraintWeights instead.
% This 1.x entry point will be removed in a future release.
% See also generateConstraintWeights.
weights = generateConstraintWeights(popsize, conV, objF, X, CorIndex, diversityDerta, stage);
end
