function [parameters, definitions] = ExperimentParameters(object, pairs)
%EXPERIMENTPARAMETERS Preserve the Name/Key/Value archive layout. Optional
% definitions describe the supplied settings, in the same setter order.
if nargin < 2, pairs = object.getParameter(); end
if isempty(pairs)
    parameters = struct('Name',{},'Key',{},'Value',{});
    if nargout > 1, definitions = describeParameters(class(object),parameters); end
    return;
end
pairs = pairs(:).';
if isstring(pairs), pairs = cellstr(pairs); end
labels = pairs(1:2:end);
% New extensions can change display labels without renaming their keys.
% Older command-line solvers may be value classes without findprop.
isHandle = isa(object,'handle');
prop = [];
if isHandle, prop = findprop(object,'ParameterKeys'); end
if ~isempty(prop) && prop.Constant && isequal(prop.GetAccess,'public')
    keys = object.ParameterKeys;
    if isstring(keys), keys = cellstr(keys); end
    if ~iscellstr(keys) || numel(keys) ~= numel(labels) || ...
            ~all(cellfun(@isvarname,keys(:))) || numel(unique(keys)) ~= numel(keys)
        error('MToP:ParameterKeys','%s needs one unique MATLAB identifier per parameter.',class(object));
    end
    keys = keys(:).';
else
    keys = cellfun(@(s) strtrim(regexp(char(s),'^[^:]+','match','once')),labels,'UniformOutput',false);
    keys = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName(keys));
end
parameters = struct('Name',labels,'Key',keys,'Value',pairs(2:2:end));
% Preserve exact scalar properties when num2str rounded a displayed value.
properties = fieldnames(object);
for k = 1:numel(parameters)
    % Keep values already supplied in their native type by legacy solvers.
    if ~isHandle || ~(ischar(parameters(k).Value) || isStringScalar(parameters(k).Value)), continue; end
    j = find(strcmpi(parameters(k).Key,properties));
    if ~isscalar(j), continue; end
    prop = findprop(object,properties{j});
    if prop.Dependent || ~isempty(prop.GetMethod), continue; end
    value = object.(properties{j});
    if (isnumeric(value) || islogical(value)) && isscalar(value) && isreal(value) && ...
            isfinite(value) && strcmp(strtrim(num2str(value)),strtrim(parameters(k).Value))
        parameters(k).Value = sprintf('%.17g',double(value));
    end
end
if nargout > 1
    definitions = describeParameters(class(object),parameters,isa(object,'Problem'));
end
end
