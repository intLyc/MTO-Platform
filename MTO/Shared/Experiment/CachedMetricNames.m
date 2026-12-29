function names = CachedMetricNames(data)
% Names of unambiguous, displayable caches, including retired metrics.
names = {};
if ~isstruct(data) || ~isfield(data,'Metrics') || ~isstruct(data.Metrics) || ...
        ~all(isfield(data.Metrics, {'Name','Result'})), return; end
for i = 1:numel(data.Metrics)
    name = data.Metrics(i).Name;
    if isStringScalar(name), name = char(name); end
    if ischar(name) && isvarname(name) && ~strcmpi(name,'Reps') && ...
            nnz(strcmp({data.Metrics.Name}, name)) == 1 && IsMetricResult(data.Metrics(i).Result)
        names{end+1} = name;
    end
end
end
