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
stamp = struct('Version',mto_version(), 'Implementation',MToPFileDigest(which(name)), ...
    'Parallel',logical(parallel), 'Base',MetricDependency(name), 'Reference','', 'Random',[]);
if startsWith(name,'HV')
    stamp.Calculator = MToPFileDigest(which('getHV'));
elseif startsWith(name,'IGDp')
    stamp.Calculator = MToPFileDigest(which('getIGDp'));
elseif startsWith(name,'IGD')
    stamp.Calculator = MToPFileDigest(which('getIGD'));
end
if ismember(name,{'HV','HV_CMT'})
    stamp.Normalization = MToPFileDigest(which('preparePooledHV'));
elseif ismember(name,{'HV_MTS','IGD_MTS','IGDp_MTS'})
    stamp.Normalization = MToPFileDigest(which('meanTaskZScore'));
end
if ~isempty(stamp.Base)
    if isfield(data,'Metrics') && any(strcmp(stamp.Base,{data.Metrics.Name}))
        stamp.BaseVersion = MetricProvenance(data,stamp.Base);
    else
        stamp.BaseVersion = MetricProvenance(data,stamp.Base,parallel);
    end
elseif ismember(name,{'HV','HV_CMT','Spread','Spread_CMT'})
    stamp.Reference = 'Pooled final fronts';
elseif any([data.Problems.M] > 1) && ~strcmp(name,'Run_Time')
    stamp.Reference = 'Problems.Optimum';
end
if ismember(name,{'IGD_AV','IGD_MTS','IGDp_MTS','HV_RefPoint'})
    if nargin < 4, refs = ResolveMTOReference(data); end
    stamp.Reference = ReferenceIdentity(refs,name);
end
if ismember(name,{'HV','HV_CMT','HV_RefPoint'}) && any([data.Problems.M] >= 5)
    % Client state is sufficient for serial Monte Carlo, not parallel workers.
    if parallel, stamp.Random = 'Worker streams'; else, stamp.Random = rng; end
end
end
