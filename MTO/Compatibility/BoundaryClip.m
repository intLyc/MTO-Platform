function Dec = BoundaryClip(Dec, Prob)
%BOUNDARYCLIP Deprecated. Use clipNormalizedDecisions instead.
% This 1.x entry point will be removed in a future release.
% See also clipNormalizedDecisions.
if nargin < 2
    Dec = clipNormalizedDecisions(Dec);
else
    Dec = clipNormalizedDecisions(Dec, Prob);
end
end
