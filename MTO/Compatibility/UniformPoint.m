function [W, N] = UniformPoint(N, M, method)
%UNIFORMPOINT Deprecated. Use generateUniformPoints instead.
% This 1.x entry point will be removed in a future release.
% See also generateUniformPoints.
if nargin < 3
    [W, N] = generateUniformPoints(N, M);
else
    [W, N] = generateUniformPoints(N, M, method);
end
end
