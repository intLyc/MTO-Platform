function base = MetricDependency(name)
%METRICDEPENDENCY Metrics that use a cached base via ReadMetricResult.
switch name
    case {'Obj_MTS','Obj_UV'}
        base = 'Obj';
    case {'IGD_AV','IGD_MTS'}
        base = 'IGD';
    case 'IGDp_MTS'
        base = 'IGDp';
    case 'HV_MTS'
        base = 'HV';
    otherwise
        base = '';
end
end
