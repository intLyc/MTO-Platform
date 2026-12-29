function parameters = ExperimentParameters(object, pairs)
%EXPERIMENTPARAMETERS Stable keys for GUI label/value pairs. Preserve exact
% scalar properties where num2str in getParameter rounded a displayed value.
if nargin < 2, pairs = object.getParameter(); end
if isempty(pairs)
    parameters = struct('Name',{},'Key',{},'Value',{});
    return;
end
pairs = pairs(:).';
labels = pairs(1:2:end);
keys = cellfun(@(s) strtrim(regexp(char(s),'^[^:]+','match','once')),labels,'UniformOutput',false);
keys = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName(keys));
parameters = struct('Name',labels,'Key',keys,'Value',pairs(2:2:end));
properties = fieldnames(object);
for k = 1:numel(parameters)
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
end
