function result = ComputeWilcoxonHolm(raw, base, minimize, mode, alpha)
%COMPUTEWILCOXONHOLM Correct all non-base comparisons within each table row.
if nargin<5,alpha=.05;end
result = ComputeWilcoxonTest(raw, base, minimize, mode, alpha, true);
end
