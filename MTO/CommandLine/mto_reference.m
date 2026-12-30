function [refs, info] = mto_reference(source, options)
%MTO_REFERENCE Inspect or override multi-objective references without saving.
%   [refs,info] = mto_reference('MOSCP2');
%   For sensor archives, info.SuggestedReference, when present, can be passed as
%   Reference to replace only the unusable historical points for analysis.
%   [refs,info] = mto_reference(D,'Reference',struct('HVPoint',[110 70]));
%   R = mto_metric(D,'HV_RefPoint','Reference',refs);
%   SOURCE is a catalog name, Problem, MTOData, or a trusted MAT filename.
%   Reference accepts a structure, one per task, or a JSON configuration.
%   Use Problem (one-based index), Name and Task for partial overrides.
%   FrontKind is known, empirical, unknown or none. Only known supports IGD.
arguments
    source
    options.Reference = []
end
session = mto_session(); %#ok<NASGU>
if ischar(source) || isStringScalar(source)
    if isfile(source), source = mto_load(source); else, source = mto_problem(source); end
end
data = [];
if isstruct(source)
    ValidateMTOData(source);
    data = source;
elseif ~isa(source,'Problem') || ~isscalar(source)
    error('MToP:InvalidReference','Supply a Problem, catalog name, MTOData or MAT file.');
end
refs = ResolveMTOReference(source,options.Reference);
if nargout > 1, info = ReferenceSummary(refs,data); end
end
