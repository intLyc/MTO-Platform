function base = MetricDependency(name)
%METRICDEPENDENCY Deprecated. Use spec = MetricDefinition(name) and spec.Base.
spec = MetricDefinition(name);
base = spec.Base;
end
