function [FrontNo, MaxFNo] = NDSort(varargin)
%NDSORT Deprecated. Use sortNondominated instead.
% This 1.x entry point will be removed in a future release.
% See also sortNondominated.
[FrontNo, MaxFNo] = sortNondominated(varargin{:});
end
