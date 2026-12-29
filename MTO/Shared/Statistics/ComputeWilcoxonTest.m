function result = ComputeWilcoxonTest(raw, base, minimize, mode, alpha, useHolm, tableData)
%COMPUTEWILCOXONTEST Per-row Wilcoxon comparisons, unadjusted by default.
% Test the repetitions in raw. Compare the unformatted table statistic
% (mean by default) for direction. A direction of -1 is better and +1 is worse.
if nargin < 5 || isempty(alpha), alpha = 0.05; end
if nargin < 6, useHolm = false; end
if nargin < 7 || isempty(tableData), tableData = mean(raw,3,'omitnan'); end
[n,k,reps] = size(raw);
validateattributes(base,{'numeric'},{'scalar','integer','>=',1,'<=',k});
validateattributes(tableData,{'numeric'},{'real','size',[n k]});
assert(ismember(mode,{'signed-rank','rank-sum'}),'MToP:StatisticsMode','Invalid Wilcoxon mode.');

% Orient both data sets to minimization before assigning failures worst.
if ~isfloat(raw), raw = double(raw); end
if ~isfloat(tableData), tableData = double(tableData); end
if ~minimize
    raw = -raw;
    tableData = -tableData;
end
raw(isnan(raw)) = Inf;
tableData(isnan(tableData)) = Inf;
reference = tableData(:,base);
direction = double(tableData > reference) - double(tableData < reference);
direction(abs(tableData-reference) <= eps(tableData)+eps(reference)) = 0;

others = setdiff(1:k,base);
result = struct('RawP',nan(n,k),'AdjustedP',nan(n,k),'Direction',direction, ...
    'Symbols',{repmat({'NA'},n,k)},'Counts',zeros(k,4));
result.Symbols(:,base) = {''};
for row = 1:n
    if reps < 2, continue; end
    y = reshape(raw(row,base,:),[],1);
    for algo = others
        x = reshape(raw(row,algo,:),[],1);
        if strcmp(mode,'signed-rank')
            result.RawP(row,algo) = signedRankP(x,y);
        else
            result.RawP(row,algo) = rankSumP(x,y);
        end
    end
    pValues = result.RawP(row,others);
    if useHolm && ~isempty(others)
        pValues = HolmAdjust(pValues);
    end
    result.AdjustedP(row,others) = pValues;
end

significant = result.AdjustedP < alpha;
result.Symbols(~isnan(result.AdjustedP)) = {'='};
result.Symbols(significant & direction < 0) = {'+'};
result.Symbols(significant & direction > 0) = {'-'};
names = {'+','-','=','NA'};
for j = 1:numel(names)
    result.Counts(:,j) = sum(strcmp(result.Symbols,names{j}),1).';
end
end

function p = rankSumP(x,y)
% Pool before tying roundoff so independent samples stay unpaired.
pooled = [x;y];
tol = eps(pooled);
tol(isinf(pooled)) = 0;
ranks = tiedrank(pooled,0,0,tol);
if all(ranks == ranks(1))
    p = 1;
else
    p = ranksum(ranks(1:numel(x)),ranks(numel(x)+1:end));
end
end

function p = signedRankP(x,y)
% The two-input form uses eps(x)+eps(y) for zero differences and ties.
if all(isfinite(x) & isfinite(y))
    p = signrank(x,y);
    return;
end
% eps(Inf) is NaN. Drop equal failures and tie all one-sided failures
% at the largest absolute rank, regardless of repetition order.
d = x-y;
tol = eps(x)+eps(y);
tol(isnan(tol)) = 0;
keep = x ~= y & abs(d) > tol;
if ~any(keep)
    p = 1;
else
    ranks = tiedrank(abs(d(keep)),0,0,tol(keep));
    p = signrank(sign(d(keep)).*ranks);
end
end
