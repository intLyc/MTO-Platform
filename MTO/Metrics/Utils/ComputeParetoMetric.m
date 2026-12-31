function result = ComputeParetoMetric(data, result, competitive, prepare, varargin)
% Shared front extraction and history evaluation for multi-objective metrics.
% prepare(data, problemIndex, tasks, reference) returns evaluate(front).
% The metric owns its reference selection, normalization, and score formula;
% competitive pools tasks and nondominates their combined optimum/fronts.
% Built-ins declare their metric name. Existing custom callbacks can still
% use the original (prepare, parallel) signature.
name = '';
if ~isempty(varargin) && ischar(varargin{1})
    name = varargin{1};
    varargin(1) = [];
end
parallel = ~isempty(varargin) && varargin{1};
result.ConvergeData.X = [];
result.ConvergeData.Y = [];
result.ParetoData.Obj = {};
result.ParetoData.Optimum = [];
if any([data.Problems.M] <= 1), return; end
if numel(varargin) > 1 && ~isempty(varargin{2})
    refs = varargin{2};
else
    refs = ResolveMTOReference(data);
end
spec = MetricDefinition(name);
CheckMetricReference(name,refs,spec);
usesPoint = strcmp(spec.Reference,'point');
if usesPoint
    points = {refs.HVPoint};
    if competitive
        [~,first] = unique([refs.Problem],'stable');
        points = points(first);
    end
end
frontsForPlot = MetricReferenceRows(refs,competitive);
if parallel
    workerPaths = ParallelMTOPath(); %#ok<NASGU>
end
% If any archive has only final objectives, the only common comparison
% is the final population. Keep previously cached curves and raw CV intact.
finalOnly = any(arrayfun(@(r) size(r.CV, 2) > 1 && size(r.Obj{1}, 1) == 1, data.Results(:)));
width = 1;
if ~finalOnly, width = max(arrayfun(@(r) size(r.CV, 2), data.Results(:))); end
recorded = ReadRunMetadata(data);
row = 1;
for p = 1:numel(data.Problems)
    problem = data.Problems(p);
    groups = num2cell(1:problem.T);
    if competitive, groups = {1:problem.T}; end
    for group = 1:numel(groups)
        tasks = groups{group};
        reference = frontsForPlot{row};
        if usesPoint
            reference = points{row};
        elseif isempty(name) && isfield(problem,'Optimum')
            reference = vertcat(problem.Optimum{tasks});
            if competitive, reference = NondominatedMetricFront(reference); end
            frontsForPlot{row} = reference;
        end
        evaluate = prepare(data, p, tasks, reference);
        for a = 1:numel(data.Algorithms)
            records = data.Results(p, a, :);
            histories = cell(1, data.Reps);
            fronts = cell(1, data.Reps);
            if parallel
                parfor r = 1:data.Reps
                    [histories{r}, fronts{r}] = evaluateHistory(records(r), tasks, evaluate, finalOnly);
                end
            else
                for r = 1:data.Reps
                    [histories{r}, fronts{r}] = evaluateHistory(records(r), tasks, evaluate, finalOnly);
                end
            end
            % Pad scores only. Re-evaluating the last front could consume RNG.
            count = max(cellfun(@numel, histories));
            for r = 1:data.Reps
                if numel(histories{r}) < count
                    histories{r}(end+1:count) = histories{r}(end);
                end
            end
            values = vertcat(histories{:});
            budget = problem.maxFE;
            if ~competitive, budget = budget / problem.T; end
            task = 0;
            if ~competitive, task = group; end
            result = StoreMetricHistory(result, row, a, values, budget, data, p, task, [], width, recorded);
            result.ParetoData.Obj(row, a, 1:data.Reps) = reshape(fronts, 1, 1, []);
        end
        result.ParetoData.Optimum{row} = frontsForPlot{row};
        row = row + 1;
    end
end
end

function [values, front] = evaluateHistory(record, tasks, evaluate, finalOnly)
count = size(record.CV, 2);
first = 1;
if finalOnly, first = count; end
values = zeros(1, count - first + 1);
for g = first:count
    front = NondominatedMetricFront(ReadFeasibleMetricFront(record, tasks, g));
    values(g - first + 1) = evaluate(front);
end
end
