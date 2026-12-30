function result = resizeMetricHistory(result, data, limit, indices)
%RESIZEMETRICHISTORY Sample measured checkpoints before padding for display.
% A previous merge may have repeated the last point of the shorter runs.
% Sampling the padded array shifts intermediate FE values on a second merge.
if ~isfield(result,'ConvergeData'), return; end
curve = result.ConvergeData;
[rows,algorithms,reps,width] = size(curve.X);
if width <= 1, return; end
if nargin < 4
    records = data.Results;
    tasks = [data.Problems.T];
else
    records = data.Results(indices{:});
    tasks = [data.Problems(indices{1}).T];
end
lengths = arrayfun(@(record) size(record.CV,2), records);
if limit >= width && max(lengths(:)) >= width, return; end
if all(lengths(:) >= width)
    curve.X = SampleDataHistory(curve.X,4,limit);
    curve.Y = SampleDataHistory(curve.Y,4,limit);
else
    if rows ~= size(lengths,1)
        lengths = lengths(repelem(1:numel(tasks),tasks),:,:);
    end
    lengths = min(lengths(:),width);
    x = reshape(curve.X,[],width);
    y = reshape(curve.Y,[],width);
    % A metric may have its own time grid. Trim only a proven final-value
    % extension in both coordinates, including repeated NaN observations.
    for n = unique(lengths(lengths < width)).'
        ids = find(lengths == n);
        padded = repeatedTail(x(ids,n:end)) & repeatedTail(y(ids,n:end));
        lengths(ids(~padded)) = width;
    end
    target = min(limit,max(lengths));
    if target == width, return; end
    for n = unique(lengths).'
        ids = lengths == n;
        columns = SampleDataHistory(1:n,2,target);
        columns(end+1:target) = n;
        x(ids,1:target) = x(ids,columns);
        y(ids,1:target) = y(ids,columns);
    end
    shape = [rows,algorithms,reps,target];
    curve.X = reshape(x(:,1:target),shape);
    curve.Y = reshape(y(:,1:target),shape);
end
result.ConvergeData = curve;
end

function same = repeatedTail(values)
same = all(values == values(:,1) | (isnan(values) & isnan(values(:,1))),2);
end
