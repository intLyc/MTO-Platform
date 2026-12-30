function weights = generateConstraintWeights(count, violations, objectives, progress, correlation, diversityDelta, stage)
%GENERATECONSTRAINTWEIGHTS Assign stage-dependent weights in objective-to-violation order.
lower = 1 ./ (1 + exp(25 * (progress - correlation)));
upper = 1 ./ (1 + exp(25 * (progress - correlation - diversityDelta)));

if lower >= upper
    upper = 0.000001;
    lower = 0;
end

step = (upper - lower) / count;
weights = lower:step:upper-step;
scaledCV = (violations - min(violations)) ./ (max(violations) - min(violations) +1.e-15);
scaledObj = (objectives - min(objectives)) ./ (max(objectives) - min(objectives) +1.e-15);
[~, order] = sort(scaledObj ./ (scaledCV + eps(0)));
weights(order) = weights;

if stage == 1
    weights = ones(1, count);
end
end
