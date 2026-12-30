function [distance, sourceIndex] = matchTransferVariables(source, target, sourceDim, targetDim, option)
%MATCHTRANSFERVARIABLES Choose a source variable for each target dimension.
% 0 samples randomly, 1 minimizes divergence across tasks, 2 excludes the
% matching index for same-task transfer. Option 2 assumes equal dimensions.
if option == 0
    sourceIndex = randi(sourceDim, 1, targetDim);
    distance = [];
    return;
end
if option == 1
    excludeSelf = false;
elseif option == 2
    excludeSelf = true;
end

targetCount = length(target);
sourceCount = length(source);
sourceMax = max(source.Decs);
sourceMin = min(source.Decs);
targetMax = max(target.Decs);
targetMin = min(target.Decs);
sourceRange = sourceMax - sourceMin;
targetRange = targetMax - targetMin;

sourceMean = mean(source.Decs);
targetMean = mean(target.Decs);

sourceDeviation = power(source.Decs - sourceMean, 2);
targetDeviation = power(target.Decs - targetMean, 2);
targetVariance = sum(targetDeviation, 1) / (targetCount - 1);
sourceIndex = zeros(1, targetDim);
distance = zeros(1, targetDim);
% The original method scales linear elements cumulatively. Reinitializing
% the deviations for each variable would change transfer decisions.
for i = 1:targetDim
    for j = 1:sourceDim
        if sourceRange(j) ~= targetRange(i)
            sourceDeviation(j) = power(power(sourceDeviation(j), 1/2) * ...
                (targetRange(i) / sourceRange(j)), 2);
        end
    end
    sourceVariance = sum(sourceDeviation, 1) / (sourceCount - 1);
    divergence = zeros(1, sourceDim);
    for j = 1:sourceDim
        divergence(j) = log2(power(sourceVariance(j), 1/2) / power(targetVariance(i), 1/2)) + ...
            (targetVariance(i) + power(sourceMean(j) - targetMean(i), 2)) / (2 * sourceVariance(j)) - 1/2;
    end
    if excludeSelf
        divergence(i) = max(divergence) + 1;
    end
    [~, best] = min(divergence);
    sourceIndex(i) = best;
    distance(i) = divergence(best);
end
end
