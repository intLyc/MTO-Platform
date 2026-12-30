function S = mto_stats(R, options)
%MTO_STATS Return Experiment statistics before formatting for the GUI.
%   S = mto_stats(R, 'Test', 'Wilcoxon Signed-rank (Holm)', 'Base', 'MFEA');
%   S = mto_stats(R, 'Test', 'Friedman (mean)', 'Base', 1);
%
%   Test accepts Wilcoxon Rank-sum, Wilcoxon Signed-rank, either with
%   the suffix ' (Holm)', Friedman (mean), Friedman (all reps), or None.
%   Show controls Wilcoxon direction using the same views as mto_table.
%   Signed-rank pairs by repetition index. Both tests return RawP and
%   AdjustedP. Undefined Wilcoxon comparisons retain the symbol 'NA'.
%   None, repetition counts and single-algorithm Wilcoxon return empty.

arguments
    R
    options.Show {mustBeTextScalar} = 'Mean'
    options.Test {mustBeTextScalar} = 'Wilcoxon Rank-sum'
    options.Base = 1
end
session = mto_session('path'); %#ok<NASGU>
[base, minimize, reps] = mto_table_input(R, options.Base);
if reps
    S = struct([]);
    return;
end
values = SummarizeExperimentTable(R.TableData, minimize, char(options.Show));
S = ExperimentStatistics(R.TableData, minimize, values, char(options.Test), base);
end
