function requirement = ReferenceRequirement(name)
% Built-in metric contracts. Derived scores inherit their base requirement.
switch name
    case {'IGD','IGDp','IGD_CMT','IGDp_CMT'}
        requirement = 'front';
    case 'HV_RefPoint'
        requirement = 'point';
    case {'HV','HV_CMT','Spread','Spread_CMT'}
        requirement = 'pooled';
    otherwise
        base = MetricDependency(name);
        if isempty(base), requirement = ''; else, requirement = ReferenceRequirement(base); end
end
end
