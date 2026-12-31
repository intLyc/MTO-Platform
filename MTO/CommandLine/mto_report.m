function [report, data] = mto_report(data, options)
%MTO_REPORT Produce GUI tables, statistics and figures from one experiment.
%   [report,D] = mto_report(D, 'Metrics', {'IGD','HV'}, ...
%       'Show','Mean&Std', 'Test','Wilcoxon Signed-rank (Holm)', ...
%       'Base',1, 'Formats',{'tex','xlsx','csv'}, ...
%       'Plots',{'Convergence','Pareto'}, 'FigureFormats',{'pdf','png'}, ...
%       'OutputDir','Results');
%
%   DATA can also be a MAT filename. Automatic reports group single- and
%   multi-objective problems. report.ProblemIndices identifies each group.
%   Group-local caches stay out of the full dataset returned in DATA.
%   Unsupported plots are recorded in report.Skipped. Report.mat and
%   Summary.json contain the tables and statistics, without raw populations.
%   The second output includes updated metric caches for optional mto_save.
%   By default only CSV tables are requested and existing files are protected.
%   Default multi-objective order: IGD, fixed-point HV, then pooled HV.
%   Explicit metrics never fall back. Reference overrides are analysis-only.

arguments
    data
    options.Metrics = {}
    options.Reference = []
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
session = mto_session('path'); %#ok<NASGU>
if ischar(data) || isStringScalar(data)
    data = mto_load(data);
else
    ValidateMTOData(data);
end
metrics = options.Metrics;
refs = [];
multi = arrayfun(@(p)any(p.M > 1),data.Problems);
grouped = isempty(metrics) && any(multi) && ~all(multi);
if any(multi) || ~isempty(options.Reference)
    refs = ResolveMTOReference(data,options.Reference);
    report.Reference = ReferenceSummary(refs,data);
    report.Reference.Automatic = isempty(metrics);
end
if grouped
    metrics = {'Obj',report.Reference.DefaultMetric};
    report.ProblemIndices = {find(~multi(:).'),find(multi(:).')};
elseif isempty(metrics)
    if isempty(refs), metrics = {'Obj'}; else, metrics = {report.Reference.DefaultMetric}; end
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
if grouped
    % Resolve overrides against the original numbering, then rebase the
    % selected tasks. A local score must never look like a full-data cache.
    results = cell(size(metrics));
    stamps = cell(size(metrics));
    report.CacheHits = false(size(metrics));
    for i = 1:numel(metrics)
        ids = report.ProblemIndices{i};
        subset = ProcessMTOData(data,'selectproblems',ids);
        localRefs = selectProblemReferences(refs,ids);
        [results{i},~,report.CacheHits(i),stamp] = ComputeExperimentMetrics(subset,metrics{i},options,localRefs);
        stamps{i} = stamp{1};
        if ~isempty(plots), plotData{i} = subset; end
    end
else
    [results, data, report.CacheHits, stamps] = ComputeExperimentMetrics(data,metrics,options,refs);
end
report.Metrics = cellfun(@(r) r.Name, results, 'UniformOutput', false);
if numel(unique(report.Metrics)) ~= numel(results)
    error('MToP:DuplicateMetric', 'Use each metric only once in a report.');
end
report.Reps = data.Reps;
if any(~cellfun(@isempty,stamps))
    report.MetricProvenance = stamps;
end
% Plan all requested files before writing the first table. An unavailable
% plot should be skipped even when an older file has the same name.
report.Files = {};
report.Skipped = {};
tableFiles = cell(numel(results),numel(formats));
statFiles = cell(size(results));
figureFiles = cell(numel(results),numel(plots));
for i = 1:numel(results)
    R = results{i};
    T = mto_table(R, 'Show', options.Show, 'Format', options.Format, ...
        'Test', options.Test, 'Base', options.Base, 'Highlight', options.Highlight);
    report.Tables(i) = T;
    for j = 1:numel(formats)
        path = fullfile(folder, 'Tables', [R.Name '.' formats{j}]);
        tableFiles{i,j} = mto_output_path(path,options.Overwrite);
    end
    if ~isempty(T.Statistics)
        statFiles{i} = mto_output_path(fullfile(folder, 'Statistics', [R.Name '.csv']), options.Overwrite);
    end
    for j = 1:numel(plots)
        kind = plots{j};
        source = data;
        override = options.Reference;
        if grouped
            source = plotData{i};
            if ~isempty(override), override = selectProblemReferences(refs,report.ProblemIndices{i}); end
        end
        [R,reason] = CompleteMetricPlots(source,R,kind,override,options.Parallel);
        if ~isempty(reason)
            report.Skipped{end+1} = sprintf('%s (%s) — %s',R.Name,kind,reason);
            continue;
        end
        targets = cellfun(@(ext) fullfile(folder,'Figures',[R.Name '-' kind '.' ext]), ...
            extensions, 'UniformOutput', false);
        rows = 1;
        if options.Split, rows = 1:size(R.TableData,1); end
        mto_figure_paths(targets,rows,options.Overwrite);
        figureFiles{i,j} = targets;
    end
    results{i} = R;
end

% Preserve metric, format and plot order in the exported manifest.
for i = 1:numel(results)
    T = report.Tables(i);
    for j = 1:numel(formats)
        report.Files{end+1} = mto_export(T,tableFiles{i,j},'Overwrite',options.Overwrite);
    end
    if ~isempty(statFiles{i})
        writeStatistics(T,statFiles{i});
        report.Files{end+1} = statFiles{i};
    end
    for j = 1:numel(plots)
        targets = figureFiles{i,j};
        if isempty(targets), continue; end
        [figs, files] = mto_plot(results{i}, plots{j}, 'Mode', mode, 'Split', options.Split, ...
            'Visible', visible, 'Save', targets, 'Overwrite', options.Overwrite);
        if strcmp(visible, 'off'), delete(figs); end
        report.Files = [report.Files, files(:).'];
    end
end
report.Files = [report.Files, {report.ReportFile, report.SummaryFile}];
variables.report = report;
if ~isempty(options.Reference)
    % Preserve the exact settings separately from the compact JSON summary.
    variables.Reference = refs;
end
WriteMTOMatFile(variables,report.ReportFile,options.Overwrite);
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
