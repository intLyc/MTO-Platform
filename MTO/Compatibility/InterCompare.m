function [size1, size2] = InterCompare(conleadpop_obj, conleadpop_con, objleadpop_obj, objleadpop_con)
%INTERCOMPARE Deprecated. Use compareConstraintLeaders instead.
% This 1.x entry point will be removed in a future release.
% See also compareConstraintLeaders.
[size1, size2] = compareConstraintLeaders(conleadpop_obj, conleadpop_con, objleadpop_obj, objleadpop_con);
end
