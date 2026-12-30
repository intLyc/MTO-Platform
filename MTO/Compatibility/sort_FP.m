function rank = sort_FP(Obj, CV, varargin)
%SORT_FP Deprecated. Use rankByFeasibility instead.
% This 1.x entry point will be removed in a future release.
% See also rankByFeasibility.
rank = rankByFeasibility(Obj, CV, varargin{:});
end
