function [betterObjective, betterViolation] = compareConstraintLeaders(conObj, conCV, objObj, objCV)
%COMPARECONSTRAINTLEADERS Count leaders from the other group in each ranking.
% Preserve the input orientation and MATLAB's default sort dimension.
[~, objIndex] = sort([objObj; conObj]);
[~, conIndex] = sort([conCV; objCV]);
count = length(conObj);
betterObjective = nnz(objIndex(1:count) > count);
betterViolation = nnz(conIndex(1:count) > count);
end
