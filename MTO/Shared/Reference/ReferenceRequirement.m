function requirement = ReferenceRequirement(name)
%REFERENCEREQUIREMENT Derived metrics inherit their base requirement.
spec = MetricDefinition(name);
requirement = spec.Reference;
end
