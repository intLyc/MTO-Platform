function result = ComputeWilcoxonHolm(raw, base, minimize, mode, alpha, tableData)
%COMPUTEWILCOXONHOLM Correct all non-base comparisons within each table row.
if nargin < 5, alpha = []; end
if nargin < 6, tableData = []; end
result = ComputeWilcoxonTest(raw, base, minimize, mode, alpha, true, tableData);
end
