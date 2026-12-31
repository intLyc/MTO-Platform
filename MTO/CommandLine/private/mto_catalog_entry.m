function [info, object] = mto_catalog_entry(name, kind, entries, displayName, instance)
% Resolve a single entry without evaluating text from a request or archive.
name = strrep(char(name), '-', '_');
matches = entries(strcmpi(name,{entries.Name}));
if isempty(matches), error('MToP:UnknownEntry','Unknown %s entry: %s.',kind,name); end
if numel(matches) ~= 1
    error('MToP:AmbiguousEntry','Multiple entries for %s. Check the catalog.',name);
end
info = matches;
info.Kind = kind;
info.Parameters = struct('Name',{},'Value',{});
object = [];
if strcmp(kind,'Metrics'), return; end
if ~strcmp(which(info.Name),info.File)
    error('MToP:CatalogPath','MATLAB does not resolve %s to %s. Check the path.', info.Name, info.File);
end
if nargin < 4, displayName = info.DisplayName; end
if nargin < 5
    object = feval(info.Name,displayName);
else
    if ~strcmp(kind,'Problems') || ~ismember('TaskParameters',properties(info.Name))
        error('MToP:TaskInstance','%s does not accept a recorded task instance.',info.Name);
    end
    mustBeTextScalar(displayName);
    validateattributes(instance,{'numeric'},{'nonempty','real','finite'});
    object = feval(info.Name,displayName,instance);
end
params = object.getParameter();
info.Parameters = struct('Name', params(1:2:end), 'Value', params(2:2:end));
end
