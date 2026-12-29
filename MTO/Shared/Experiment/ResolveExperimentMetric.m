function [result, data, cached] = ResolveExperimentMetric(data, name, parallel)
% Resolve a catalog metric once and keep the Experiment module's cache format.
index = [];
if isfield(data, 'Metrics') && ~isempty(data.Metrics)
    index = find(strcmp({data.Metrics.Name}, name), 1);
end
cached = ~isempty(index);
if cached
    result = LegacyMetricResult(data.Metrics(index).Result, name);
    return;
end
if (startsWith(name,'IGD') || strcmp(name,'HV_RefPoint')) && ...
        isfield(data.Problems,'Optimum') && any([data.Problems.M]>1)
    for i = 1:numel(data.Problems)
        p = data.Problems(i);
        ref = p.Optimum;
        % FunctionProblem represents an omitted reference by a 0-by-M
        % matrix. Leave historical problem conventions and caches alone.
        if iscell(ref) && any(cellfun(@(v) isempty(v) && size(v,2)>1,ref)) && ...
                isfield(p,'Fnc') && iscell(p.Fnc) && any(cellfun(@(f) isa(f,'function_handle') && ...
                contains(func2str(f),'EvaluateApplicationTask('),p.Fnc))
            error('MToP:MissingReference','%s requires a reference for %s. Supply Optimum when constructing the task.',...
                name,data.Problems(i).Name);
        end
    end
end
stamp = MetricProvenance(data, name, parallel);
result = feval(name, data, parallel);
if ~isempty(stamp), data.Meta.MetricCache.(name) = stamp; end
entry.Name = name;
entry.Result = result;
if ~isfield(data, 'Metrics') || isempty(data.Metrics)
    data.Metrics = entry;
else
    index = numel(data.Metrics) + 1;
    data.Metrics(index).Name = name;
    data.Metrics(index).Result = result;
end
end
