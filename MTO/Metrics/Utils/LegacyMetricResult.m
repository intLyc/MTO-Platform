function result = LegacyMetricResult(result, name)
%LEGACYMETRICRESULT Interpret built-in caches written before IsRelative.
% Work on a value copy. Never overwrite the archived scores or guess the
% dependencies of a custom metric.
if ~isstruct(result) || ~isscalar(result) || isfield(result, 'IsRelative'), return; end
switch name
    case {'Obj', 'Obj_AV', 'Obj_CMT', 'Obj_Neg', 'CV', 'FR', 'Run_Time', ...
          'IGD', 'IGD_AV', 'IGD_CMT', 'IGDp', 'IGDp_CMT', 'HV_RefPoint'}
        result.IsRelative = false;
    case {'HV', 'HV_CMT', 'HV_MTS', 'IGD_MTS', 'IGDp_MTS', 'Spread', ...
          'Spread_CMT', 'Obj_NBR', 'Obj_UV', 'Obj_MTS'}
        result.IsRelative = true;
end
end
