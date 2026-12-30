function applyParameterValues(object, values, maxFE)
%APPLYPARAMETERVALUES Call both historical setter signatures without output.
% Some problems recompute maxFE on a dimension change. When the user also
% supplied a budget, apply it last, as in a second individual GUI edit.
object.setParameter(values);
if nargin > 2 && isfinite(maxFE) && isa(object,'Problem') && object.maxFE ~= maxFE
    object.setRunParameter({sprintf('%.17g',object.N),sprintf('%.17g',maxFE)});
end
end
