function [report, data] = mto_report(data, options)
%MTO_REPORT Produce GUI tables, statistics and figures from one experiment.
%   [report,D] = mto_report(D, 'Metrics', {'IGD','HV'}, ...
%       'Show','Mean&Std', 'Test','Wilcoxon Signed-rank (Holm)', ...
%       'Base',1, 'Formats',{'tex','xlsx','csv'}, ...
%       'Plots',{'Convergence','Pareto'}, 'FigureFormats',{'pdf','png'}, ...
%       'OutputDir','Results');
%
%   DATA can also be a MAT filename. Metrics are computed on the full data
%   once. Unsupported plots are recorded in report.Skipped. Report.mat and
%   Summary.json contain the tables and statistics, without raw populations.
%   The second output includes updated metric caches for optional mto_save.
%   By default only CSV tables are requested and existing files are protected.

arguments
    data
    options.Metrics = {}
    options.Parallel (1,1) logical = false
    options.UseCache (1,1) logical = true
    options.ForceRecompute (1,1) logical = false
    options.Verbose (1,1) logical = false
    options.Show {mustBeTextScalar} = 'Mean'
    options.Format {mustBeTextScalar} = ''
    options.Test {mustBeTextScalar} = 'None'
    options.Base = 1
    options.Highlight {mustBeTextScalar} = 'Best&Worst'
    options.Formats = {'csv'}
    options.Plots = {}
    options.Mode {mustBeTextScalar} = 'Log'
    options.Split (1,1) logical = false
    options.FigureFormats = {'pdf'}
    options.Visible {mustBeTextScalar} = 'off'
    options.OutputDir {mustBeTextScalar} = 'Results'
    options.Overwrite (1,1) logical = false
end
if ischar(data) || isStringScalar(data)
    data = mto_load(data);
else
    ValidateMTOData(data);
end
metrics = options.Metrics;
if isempty(metrics)
    if any([data.Problems.M] > 1), metrics = {'IGD'}; else, metrics = {'Obj'}; end
end
if ischar(metrics) || isstring(metrics), metrics = cellstr(metrics); end
formats = choices(options.Formats, {'tex','csv','xlsx'});
plots = choices(options.Plots, {'Convergence','Pareto'});
extensions = choices(options.FigureFormats, {'pdf','png','eps','fig'});
visible = validatestring(options.Visible, {'on','off'});
mode = validatestring(options.Mode, {'Log','Log Type2','Log Range','Normal','Norm Range'});
if ~isempty(plots) && isempty(extensions)
    error('MToP:FigureFormat','Choose a FigureFormats entry for the requested plots.');
end

report.ReportFile = mto_output_path(fullfile(options.OutputDir,'Report.mat'), options.Overwrite);
folder = fileparts(report.ReportFile);
report.SummaryFile = mto_output_path(fullfile(folder,'Summary.json'), options.Overwrite);
[results, data, report.CacheHits, stamps] = mto_compute_metrics(data, metrics, options);
report.Metrics = cellfun(@(r) r.Name, results, 'UniformOutput', false);
if numel(unique(report.Metrics)) ~= numel(results)
    error('MToP:DuplicateMetric', 'Use each metric only once in a report.');
end
report.Reps = data.Reps;
if any(~cellfun(@isempty,stamps))
    report.MetricProvenance = stamps;
end
report.Files = {};
report.Skipped = {};
for i = 1:numel(results)
    R = results{i};
    T = mto_table(R, 'Show', options.Show, 'Format', options.Format, ...
        'Test', options.Test, 'Base', options.Base, 'Highlight', options.Highlight);
    report.Tables(i) = T;
    for j = 1:numel(formats)
        path = fullfile(folder, 'Tables', [R.Name '.' formats{j}]);
        report.Files{end+1} = mto_export(T, path, 'Overwrite', options.Overwrite);
    end
    if ~isempty(T.Statistics)
        path = mto_output_path(fullfile(folder, 'Statistics', [R.Name '.csv']), options.Overwrite);
        writeStatistics(T, path);
        report.Files{end+1} = path;
    end
    for j = 1:numel(plots)
        kind = plots{j};
        if (strcmp(kind,'Convergence') && ~isfield(R,'ConvergeData')) || ...
                (strcmp(kind,'Pareto') && ~isfield(R,'ParetoData'))
            report.Skipped{end+1} = sprintf('%s has no %s data.', R.Name, kind);
            continue;
        end
        targets = cellfun(@(ext) fullfile(folder,'Figures',[R.Name '-' kind '.' ext]), ...
            extensions, 'UniformOutput', false);
        [figs, files] = mto_plot(R, kind, 'Mode', mode, 'Split', options.Split, ...
            'Visible', visible, 'Save', targets, 'Overwrite', options.Overwrite);
        if strcmp(visible, 'off'), delete(figs); end
        report.Files = [report.Files, files(:).'];
    end
end
report.Files = [report.Files, {report.ReportFile, report.SummaryFile}];
save(report.ReportFile, 'report');
[fid, msg] = fopen(report.SummaryFile,'w','n','UTF-8');
if fid < 0, error('MToP:WriteSummary','%s', msg); end
cleanup = onCleanup(@() fclose(fid));
fprintf(fid, '%s\n', jsonencode(report,'PrettyPrint',true));
end

function values = choices(request, valid)
if ischar(request) || isstring(request), request = cellstr(request); end
if ~iscellstr(request)
    error('MToP:ReportOption', 'Expected a name or a list of names.');
end
values = cellfun(@(s) validatestring(s,valid), request, 'UniformOutput', false);
values = unique(values, 'stable');
end

function writeStatistics(T, file)
% Preserve numeric p-values alongside the rounded GUI table.
S = T.Statistics;
algorithms = T.ColumnName(:);
base = algorithms{T.Base};
if isfield(S,'MeanRanks')
    k = numel(algorithms);
    out = table(algorithms, repmat({base},k,1), S.MeanRanks(:), S.RawP(:), ...
        S.AdjustedP(:), S.Significant(:), repmat(S.OverallP,k,1), ...
        'VariableNames', {'Algorithm','Base','MeanRank','RawP','AdjustedP','Significant','OverallP'});
else
    [n,k] = size(S.RawP);
    out = table(repmat(T.RowName(1:n),k,1), repelem(algorithms,n), ...
        repmat({base},n*k,1), S.RawP(:), S.AdjustedP(:), S.Symbols(:), ...
        'VariableNames', {'MetricRow','Algorithm','Base','RawP','AdjustedP','Symbol'});
end
writetable(out, file);
end
