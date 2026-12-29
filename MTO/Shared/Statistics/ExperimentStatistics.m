function [result, view, labels, testData] = ExperimentStatistics(raw, minimize, values, mode, base, view)
%EXPERIMENTSTATISTICS Test repetitions and optionally annotate formatted cells.
% The numeric result retains all undefined comparisons. Only the GUI-style
% display blanks them out. Friedman rankings remain separate from data rows.
result = struct([]);
labels = {};
testData = {};
if strcmp(mode, 'None') || isempty(raw), return; end
k = size(raw, 2);
switch mode
    case {'Friedman (mean)', 'Friedman (all reps)'}
        if strcmp(mode, 'Friedman (all reps)'), kind = 'all reps';
        else, kind = 'mean'; end
        result = ComputeFriedmanHolm(raw, base, minimize, kind);
        if nargout < 2, return; end
        testData = repmat({''}, 2, k);
        if result.Valid
            testData(1, :) = arrayfun(@(x) sprintf('%.2f', x), result.MeanRanks, 'UniformOutput', false);
            for i = setdiff(1:k, base)
                testData{2, i} = sprintf('%.4f', result.AdjustedP(i));
                if result.Significant(i), testData{2, i} = [testData{2, i}, '*']; end
            end
        end
        testData{2, base} = 'Base';
        labels = {'Ranking'; 'p-value'};
        view = [view; testData];
    case {'Wilcoxon Rank-sum', 'Wilcoxon Signed-rank', ...
          'Wilcoxon Rank-sum (Holm)', 'Wilcoxon Signed-rank (Holm)'}
        if k < 2, return; end
        if contains(mode, 'Signed-rank'), kind = 'signed-rank';
        else, kind = 'rank-sum'; end
        result = ComputeWilcoxonTest(raw, base, minimize, kind, [], endsWith(mode, '(Holm)'), values);
        if nargout < 2, return; end
        testData = result.Symbols;
        testData(strcmp(testData, 'NA')) = {''};
        view = cellfun(@(v, t) [v, repmat(' ', 1, ~isempty(t)), t], view, testData, 'UniformOutput', false);
        summary = cell(1, k);
        for i = 1:k
            if i == base, summary{i} = 'Base';
            else, summary{i} = sprintf('%d / %d / %d', result.Counts(i, 1:3)); end
        end
        labels = {'+ / - / ='};
        testData = [testData; summary];
        view = [view; summary];
    otherwise
        error('MToP:StatisticsMode', 'Unknown statistical test "%s".', mode);
end
end
