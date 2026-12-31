function [result, reason] = CompleteMetricPlots(data, result, kind, override, parallel)
%COMPLETEMETRICPLOTS Recover a missing plot for the displayed scores only.
% Never refresh the archive or substitute today's scores for a measurement.
if nargin < 4, override = []; end
if nargin < 5, parallel = false; end
reason = '';
switch kind
    case 'Convergence'
        field = 'ConvergeData';
    case 'Pareto'
        field = 'ParetoData';
    otherwise
        reason = 'Select a convergence or Pareto plot.';
        return;
end
if hasPlot(result,field), return; end
name = result.Name;
pareto = strcmp(field,'ParetoData');
spec = MetricDefinition(name);
multi = ~isempty(spec.Reference);
derived = ~isempty(spec.Base);
% A historical name alone must never dispatch an arbitrary function.
if (pareto && (~multi || derived)) || ...
        (~multi && ~derived && ~spec.History)
    reason = sprintf('%s has no saved %s plot or built-in calculation for it.',name,kind);
    return;
end
if any([data.Problems.M] >= spec.SampleFrom)
    reason = ['Cannot verify the original Monte Carlo samples. ' ...
        'Recalculate the metric separately to plot a new estimate.'];
    return;
end
state = rng;
restore = onCleanup(@() rng(state));
try
    if pareto
        % ComputeParetoMetric accepts final-only populations with a full
        % violation history. Avoid scoring every intermediate population.
        for k = 1:numel(data.Results)
            data.Results(k).Obj = cellfun(@(v)v(end,:,:),data.Results(k).Obj,'UniformOutput',false);
        end
    end
    ValidateMTOData(data);
    options.Reference = override;
    options.Parallel = parallel;
    options.UseCache = false;
    options.ForceRecompute = false;
    options.Verbose = false;
    fresh = ComputeExperimentMetrics(data,name,options);
    if ~isequal(string(result.RowName(:)),string(fresh.RowName(:))) || ...
            ~isequal(string(result.ColumnName(:)),string(fresh.ColumnName(:))) || ...
            (isfield(result,'Metric') && ~strcmp(result.Metric,fresh.Metric)) || ...
            ~sameScores(result.TableData,fresh.TableData)
        reason = sprintf(['Recalculated %s does not match the displayed scores, labels or direction. ' ...
            'The archived table has been kept without adding a new plot.'],name);
    elseif ~hasPlot(fresh,field)
        reason = sprintf('The recorded results cannot supply a complete %s plot for %s.',kind,name);
    else
        result.(field) = fresh.(field);
    end
catch err
    reason = sprintf('Cannot recover the %s plot for %s. %s',kind,name,err.message);
end
end

function yes = hasPlot(result,field)
yes = false;
if ~isfield(result,field) || ~isstruct(result.(field)) || ~isscalar(result.(field)), return; end
plotData = result.(field);
scores = result.TableData;
if strcmp(field,'ConvergeData')
    yes = all(isfield(plotData,{'X','Y'})) && isnumeric(plotData.X) && ...
        isnumeric(plotData.Y) && ~isempty(plotData.X) && ndims(plotData.X) <= 4 && ...
        isequal(size(plotData.X),size(plotData.Y)) && ...
        isequal(size(plotData.Y(:,:,:,end)),size(scores));
else
    yes = all(isfield(plotData,{'Obj','Optimum'})) && iscell(plotData.Obj) && ...
        ~isempty(plotData.Obj) && isequal(size(plotData.Obj),size(scores)) && ...
        (isempty(plotData.Optimum) || (iscell(plotData.Optimum) && numel(plotData.Optimum)==size(scores,1)));
end
end

function same = sameScores(old,current)
% Compare each measurement, including failed runs and signed infinities.
same = isequaln(old,current);
if same || ~isequal(size(old),size(current)), return; end
finite = isfinite(old) & isfinite(current);
if ~isequaln(old(~finite),current(~finite)), return; end
x = double(old(finite));
y = double(current(finite));
scale = max(abs(x),abs(y));
tolerance = 64 * eps(scale);
if isa(old,'single') || isa(current,'single')
    tolerance = double(eps(single(scale)));
end
same = all(abs(x-y) <= tolerance,'all');
end
