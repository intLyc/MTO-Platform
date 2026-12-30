function new_pop = m_transfer1(prev, this, prevDims, thisDims, nTransfer, order, option)
%M_TRANSFER1 Deprecated. Use transferMappedDecisions instead.
% This 1.x entry point will be removed in a future release.
% See also transferMappedDecisions.
new_pop = transferMappedDecisions(prev, this, prevDims, thisDims, nTransfer, order, option);
end
