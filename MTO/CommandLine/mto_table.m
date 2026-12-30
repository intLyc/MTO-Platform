function T = mto_table(R, options)
%MTO_TABLE Format one metric as in the Experiment module.
%   T = mto_table(R, 'Show', 'Mean&Std', 'Test', 'Wilcoxon Signed-rank (Holm)', ...
%       'Base', 1, 'Highlight', 'Best&Worst');
%   T.Data contains unrounded values. T.DisplayData includes symbols and
%   summary rows. T.Highlight marks best cells as in GUI LaTeX exports.
%   T.Worst marks the additional red cells shown in the GUI.
%
%   Show accepts Mean, Mean&Std, Std, Median, Best and Worst. Format uses
%   MATLAB formatting, e.g. '%.4e (%.2e)' for Mean&Std. See mto_stats for
%   tests and mto_export to save T as a CSV, XLSX or LaTeX file.

arguments
    R
    options.Show {mustBeTextScalar} = 'Mean'
    options.Format {mustBeTextScalar} = ''
    options.Test {mustBeTextScalar} = 'None'
    options.Base = 1
    options.Highlight {mustBeTextScalar, mustBeMember(options.Highlight, ...
        {'None', 'Best', 'Best&Worst'})} = 'Best&Worst'
end
session = mto_session('path'); %#ok<NASGU>
[base, minimize, reps] = mto_table_input(R, options.Base);
T.RowName = R.RowName(:);
T.ColumnName = R.ColumnName(:);
T.Base = base;
T.Show = char(options.Show);
T.Test = char(options.Test);
T.HighlightType = char(options.Highlight);
T.Format = char(options.Format);
if reps
    T.Data = R.TableData;
    T.DisplayData = sprintfc('%d', T.Data);
    T.Statistics = struct([]);
    T.Highlight = zeros(size(T.Data));
    T.Worst = false(size(T.Data));
    T.Test = 'None';
    T.Format = '%d';
    T.HighlightType = 'None';
    return;
end
if isempty(T.Format), T.Format = ExperimentTableFormat(T.Show); end
[T.Data, view] = SummarizeExperimentTable(R.TableData, minimize, T.Show, T.Format);
if ~isequal(size(view), size(T.Data))
    error('MToP:TableFormat', 'Use two conversions for Mean&Std and one for other views.');
end
[T.Statistics, T.DisplayData, extra] = ExperimentStatistics( ...
    R.TableData, minimize, T.Data, T.Test, base, view);
if ~isempty(extra), T.RowName = [T.RowName; extra]; end
[T.Highlight, T.Worst] = ExperimentTableHighlights(T.Data, T.DisplayData, minimize, T.HighlightType);
end
