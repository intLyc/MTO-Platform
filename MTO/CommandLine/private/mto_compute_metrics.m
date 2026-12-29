function [result, data, cached, stamps] = mto_compute_metrics(data, names, options)
% The public entry point or report has already validated the dataset.
scalar = (ischar(names) && isrow(names)) || (isstring(names) && isscalar(names));
if ischar(names) || isstring(names), names = cellstr(names); end
if isempty(names) || ~iscellstr(names)
    error('MToP:InvalidMetric', 'Specify a metric name or a list of names.');
end
catalog = mto_list('Metrics');
work = data;
if (~options.UseCache || options.ForceRecompute) && isfield(work, 'Metrics')
    work = rmfield(work, 'Metrics');
    if isfield(work,'Meta') && isstruct(work.Meta) && isscalar(work.Meta) && ...
            isfield(work.Meta,'SchemaVersion') && isequal(work.Meta.SchemaVersion,2) && isfield(work.Meta,'MetricCache')
        work.Meta = rmfield(work.Meta,'MetricCache');
    end
end
result = cell(size(names));
cached = false(size(names));
stamps = cell(size(names));
% On refresh evaluate requested bases before dependants. Keep caller order.
order = 1:numel(names);
if options.ForceRecompute || (isfield(data,'Meta') && isstruct(data.Meta) && isscalar(data.Meta) && ...
        isfield(data.Meta,'SchemaVersion') && isequal(data.Meta.SchemaVersion,2))
    keys = strrep(names,'-','_');
    for k = order
        canonical = find(strcmpi(keys{k},{catalog.Name}),1);
        if isempty(canonical), continue; end
        dependency = MetricDependency(catalog(canonical).Name);
        j = find(strcmpi(keys,dependency),1);
        if ~isempty(j) && find(order==j,1) > find(order==k,1)
            order(order == j) = [];
            first = find(order == k,1);
            order = [order(1:first-1), j, order(first:end)];
        end
    end
end
for i = order
    if strcmpi(names{i}, 'Reps')
        name = 'Reps';
        value = CreateMetricResult(data, 'Min', false, false);
        value.TableData = repmat(data.Reps, numel(data.Problems), numel(data.Algorithms));
    else
        name = mto_metric_name(catalog, names{i}, work);
        [value, work, cached(i)] = ResolveExperimentMetric(work, name, options.Parallel);
        if nargout > 3, stamps{i} = MetricProvenance(work,name); end
        if isempty(value.TableData)
            error('MToP:IncompatibleMetric', 'Metric %s has no values for this dataset.', name);
        end
    end
    value.Name = name;
    result{i} = value;
    if options.Verbose
        fprintf('MToP metric %s (cache hit = %d)\n', name, cached(i));
    end
end
if ~isequal(order,1:numel(names)) && isfield(work,'Metrics')
    [~,indices] = ismember(cellfun(@(r)r.Name,result,'UniformOutput',false),{work.Metrics.Name});
    % Keep prior cache entries in place, including unrelated or retired metrics.
    previous = 0;
    if options.UseCache && ~options.ForceRecompute && isfield(data,'Metrics')
        previous = numel(data.Metrics);
    end
    work.Metrics = work.Metrics([1:previous,unique(reshape(indices(indices>previous),1,[]),'stable')]);
end
if scalar, result = result{1}; end
if ~options.UseCache || ~isfield(work, 'Metrics'), return; end
if ~options.ForceRecompute || ~isfield(data, 'Metrics') || isempty(data.Metrics)
    data = work;
    return;
end
% Refreshing a base invalidates only its unrefreshed derived entries.
fresh = {work.Metrics.Name};
drop = false(size(data.Metrics));
for j = 1:numel(data.Metrics)
    name = data.Metrics(j).Name;
    drop(j) = ismember(MetricDependency(name),fresh) && ~ismember(name,fresh);
    if drop(j) && ~isempty(MetricProvenance(data,name))
        data.Meta.MetricCache = rmfield(data.Meta.MetricCache,name);
    end
end
data.Metrics(drop) = [];
% Preserve the order and contents of unrelated cached metrics on refresh.
for j = 1:numel(work.Metrics)
    entry = work.Metrics(j);
    index = find(strcmp({data.Metrics.Name}, entry.Name), 1);
    if isempty(index), index = numel(data.Metrics) + 1; end
    data.Metrics(index).Name = entry.Name;
    data.Metrics(index).Result = entry.Result;
    stamp = MetricProvenance(work,entry.Name);
    if ~isempty(stamp), data.Meta.MetricCache.(entry.Name) = stamp; end
end
end
