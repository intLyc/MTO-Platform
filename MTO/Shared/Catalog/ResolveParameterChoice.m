function text = ResolveParameterChoice(className,def,value)
% Only declared tokens can cross the JSON and replay boundaries.
if (ischar(value) && isrow(value)) || (isStringScalar(value) && ~ismissing(value))
    text = char(value);
    tokens = {text};
    if strcmp(def.Type,'operators'), tokens = strsplit(text,'/','CollapseDelimiters',false); end
    if all(ismember(tokens,def.Options)), return; end
end
error('MToP:ParameterType','%s.%s accepts %s (%s).', ...
    className,def.Key,strjoin(def.Options,', '),def.Type);
end
