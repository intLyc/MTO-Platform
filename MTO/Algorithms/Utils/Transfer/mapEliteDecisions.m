function mapped = mapEliteDecisions(target, source, elite)
%MAPELITEDECISIONS Fit a regularized linear map from paired populations.
% Rows are solutions. Pad the narrower domain for training, then return
% only the target decision variables of each mapped elite.
targetDim = size(target, 2);
sourceDim = size(source, 2);
if targetDim < sourceDim
    target(:, targetDim+1:sourceDim) = 0;
elseif targetDim > sourceDim
    source(:, sourceDim+1:targetDim) = 0;
end
[count, dimension] = size(target);
targetFeatures = [target'; ones(1, count)];
sourceFeatures = [source'; ones(1, count)];
gram = sourceFeatures * sourceFeatures';
crossProduct = targetFeatures * sourceFeatures';
penalty = 1e-5 * eye(dimension + 1);
penalty(end, end) = 0;
weights = crossProduct / (gram + penalty);
weights(end, :) = [];
weights(:, end) = [];
if targetDim > sourceDim
    elite(:, sourceDim+1:targetDim) = 0;
end
mapped = (weights * elite')';
mapped = mapped(:, 1:targetDim);
end
