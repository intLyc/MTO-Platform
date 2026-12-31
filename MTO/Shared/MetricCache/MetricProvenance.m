function stamp = MetricProvenance(data, name, parallel, refs)
%METRICPROVENANCE Read the saved stamp, or describe a new calculation.
% An absent stamp means unknown. Never relabel an old result on a cache hit.
stamp = [];
if ~isfield(data,'Meta') || ~isstruct(data.Meta) || ~isscalar(data.Meta), return; end
meta = data.Meta;
if nargin < 3
    if isfield(meta,'MetricCache') && isstruct(meta.MetricCache) && ...
            isscalar(meta.MetricCache) && isfield(meta.MetricCache,name)
        stamp = meta.MetricCache.(name);
    end
    return;
end
if ~isfield(meta,'SchemaVersion') || ~isequal(meta.SchemaVersion,2), return; end
spec = MetricDefinition(name);
stamp = struct('Version',mto_version(), 'Implementation',MToPFileDigest(which(name)), ...
    'Parallel',logical(parallel), 'Base',spec.Base, 'Reference','', 'Random',[]);
if ~isempty(spec.Calculator)
    stamp.Calculator = MToPFileDigest(which(spec.Calculator));
end
if ~isempty(spec.Normalization)
    stamp.Normalization = MToPFileDigest(which(spec.Normalization));
end
if ~isempty(stamp.Base)
    if isfield(data,'Metrics') && any(strcmp(stamp.Base,{data.Metrics.Name}))
        stamp.BaseVersion = MetricProvenance(data,stamp.Base);
    else
        stamp.BaseVersion = MetricProvenance(data,stamp.Base,parallel);
    end
elseif strcmp(spec.Reference,'pooled')
    stamp.Reference = 'Pooled final fronts';
elseif any([data.Problems.M] > 1) && strcmp(spec.Input,'Results')
    stamp.Reference = 'Problems.Optimum';
end
if strcmp(spec.Reference,'point') || (strcmp(spec.Reference,'front') && ~isempty(spec.Base))
    if nargin < 4, refs = ResolveMTOReference(data); end
    stamp.Reference = ReferenceIdentity(refs,name);
end
if isempty(spec.Base) && any([data.Problems.M] >= spec.SampleFrom)
    % Client state is sufficient for serial Monte Carlo, not parallel workers.
    if parallel, stamp.Random = 'Worker streams'; else, stamp.Random = rng; end
end
end
