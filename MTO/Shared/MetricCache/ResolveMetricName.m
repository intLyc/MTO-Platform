function [name, entry] = ResolveMetricName(catalog, requested, work)
% Resolve GUI labels against actual metric files before any dynamic call.
entry = [];
matches = find(strcmpi({catalog.Name}, strrep(requested, '-', '_')));
if isempty(matches)
    % Retired metrics are read from a unique existing cache only. A cache
    % bypass or refresh must still resolve a real metric implementation.
    name = strrep(requested, '-', '_');
    if any(strcmp(CachedMetricNames(work), name)), return; end
end
if numel(matches) ~= 1
    error('MToP:UnknownMetric', 'Unknown or ambiguous metric "%s".', requested);
end
entry = catalog(matches);
name = entry.Name;
expected = entry.File;
actual = which(name);
if ~strcmp(actual, expected)
    if usejava('jvm') && ~isempty(actual) && ...
            java.io.File(actual).getCanonicalFile().equals(java.io.File(expected).getCanonicalFile())
        return;
    end
    error('MToP:MetricPath', 'Expected %s at "%s", found "%s".', name, expected, actual);
end
end
