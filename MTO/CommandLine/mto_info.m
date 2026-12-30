function [info, object] = mto_info(name, kind)
%MTO_INFO Look up a catalog entry and its default parameters.
%   [info, algo] = mto_info('MO-MFEA','Algorithms');
%   info.ParameterSchema lists keys, aliases, accepted types and defaults.
%   Only the requested class is instantiated. Constructing a problem calls
%   setTasks, so use mto_list for discovery without loading problem data.
session = mto_session(); %#ok<NASGU>
if nargin < 2
    kinds = {'Algorithms','Problems','Metrics'};
else
    kinds = {validatestring(kind, {'Algorithms','Problems','Metrics'})};
end
name = strrep(char(name), '-', '_');
info = [];
for i = 1:numel(kinds)
    entries = mto_list(kinds{i});
    matches = entries(strcmpi(name, {entries.Name}));
    if isempty(matches), continue; end
    if numel(matches) > 1 || ~isempty(info)
        error('MToP:AmbiguousEntry', 'Multiple entries for %s. Check the catalog and specify a category.', name);
    end
    info = matches;
    info.Kind = kinds{i};
end
if isempty(info), error('MToP:UnknownEntry', 'Unknown catalog entry: %s.', name); end
[info, object] = mto_catalog_entry(info.Name, info.Kind, info);
if ~isempty(object)
    pairs = [{info.Parameters.Name}; {info.Parameters.Value}];
    [~,info.ParameterSchema] = ExperimentParameters(object,pairs(:).');
end
if isa(object,'Problem') && max(object.M)>1
    info.Reference = ReferenceSummary(ResolveMTOReference(object));
elseif strcmp(info.Kind,'Metrics')
    info.ReferenceRequirement = ReferenceRequirement(info.Name);
end
end
