function [minObj, minCV, min_idx] = min_FP(Obj, CV, ep)
%MIN_FP Deprecated. Use bestByFeasibility instead.
% This 1.x entry point will be removed in a future release.
% See also bestByFeasibility.
if nargin < 3
    [minObj, minCV, min_idx] = bestByFeasibility(Obj, CV);
else
    [minObj, minCV, min_idx] = bestByFeasibility(Obj, CV, ep);
end
end
