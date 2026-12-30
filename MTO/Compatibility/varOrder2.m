function [order1, order] = varOrder2(prev, this, prevDims, thisDims, option)
%VARORDER2 Deprecated. Use matchTransferVariables instead.
% This 1.x entry point will be removed in a future release.
% See also matchTransferVariables.
[order1, order] = matchTransferVariables(prev, this, prevDims, thisDims, option);
end
