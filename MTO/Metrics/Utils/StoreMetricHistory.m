function result = StoreMetricHistory(result, row, algorithm, values, budget, data, p, task, baseX, width, recorded)
% Store a repetitions-by-checkpoints matrix without squeezing singleton axes.
reps = size(values, 1);
count = size(values, 2);
result.TableData(row, algorithm, 1:reps) = values(:, end);
if nargin >= 9 && ~isempty(baseX)
    x = reshape(baseX, reps, count);
else
    x = repmat((1:count) ./ count .* budget, reps, 1);
end
% Legacy archives retain their original coordinates. In mixed datasets
% replace the estimate only for repetitions with recorded sampling times.
if nargin >= 8 && isstruct(data) && isscalar(data) && isfield(data,'Results')
    % Built-ins resolve the complete source map once per metric.
    if nargin < 11, recorded = ReadRunMetadata(data); end
    for r = 1:reps
        h = recorded(p,algorithm,r);
        fe = [];
        if task > 0 && isfield(h,'TaskCheckpointFE') && isnumeric(h.TaskCheckpointFE) && ...
                size(h.TaskCheckpointFE,1) == data.Problems(p).T
            fe = double(h.TaskCheckpointFE(task,:));
        elseif isfield(h,'CheckpointFE') && isnumeric(h.CheckpointFE) && isvector(h.CheckpointFE)
            fe = reshape(double(h.CheckpointFE),1,[]);
            % The standard task view uses *average* evaluations per task.
            if task > 0, fe = fe ./ data.Problems(p).T; end
        end
        n = size(data.Results(p,algorithm,r).CV,2);
        if isempty(fe) || ~isreal(fe) || any(~isfinite(fe) | fe < 0) || ...
                any(diff(fe) < 0) || numel(fe) ~= n
            % Estimate against this run's length before plotting any padding.
            if n < count && (nargin < 9 || isempty(baseX))
                x(r,:) = min(1:count,n) ./ n .* budget;
            end
            continue;
        end
        if count == 1
            x(r,:) = fe(end);
        elseif numel(fe) <= count
            x(r,:) = fe(min(1:count,end));
        end
    end
end
% Different problems or algorithms may also have unequal histories. Extend
% only the plotted arrays with the last recorded point, never with zeros.
if nargin >= 10 && count < width
    x(:,count+1:width) = repmat(x(:,end),1,width-count);
    values(:,count+1:width) = repmat(values(:,end),1,width-count);
    count = width;
end
result.ConvergeData.Y(row, algorithm, 1:reps, 1:count) = reshape(values, 1, 1, reps, count);
result.ConvergeData.X(row, algorithm, 1:reps, 1:count) = reshape(x, 1, 1, reps, count);
end
