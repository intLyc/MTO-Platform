function definitions = describeParameters(provider, parameters, isProblem)
%DESCRIBEPARAMETERS Machine-readable settings in getParameter order.
% May also inspect stored descriptors. Never instantiate a recorded class.
if nargin < 3, isProblem = false; end
entry = struct('Key','','Label','','Type','','Default',[], ...
    'Aliases',{{}},'Options',{{}},'PublicKey','');
definitions = repmat(entry,size(parameters));
keys = {parameters.Key};
for i = 1:numel(parameters)
    key = parameters(i).Key;
    d = entry;
    d.Key = key;
    d.Label = parameters(i).Name;
    if isProblem
        [d.PublicKey,d.Aliases] = publicSetting(key);
    end
    alias = shortName(key, d.Label);
    if ~isempty(alias), d.Aliases{end+1} = alias; end
    % Existing keys always take precedence over shorthand.
    d.Aliases = setdiff(d.Aliases,keys,'stable');
    d.Default = parameters(i).Value;
    % String choices are declared by the parameter label. A list of
    % operators uses the slash-separated default of its public property.
    choices = regexp(d.Label, '\(([A-Za-z]\w*(?:/[A-Za-z]\w*)+)\)$', 'tokens', 'once');
    if ~isempty(choices)
        d.Type = 'choice';
        d.Options = strsplit(choices{1}, '/');
    elseif endsWith(d.Label, '(split with /)', 'IgnoreCase', true)
        d.Type = 'operators';
        d.Options = operatorChoices(provider, alias, d.Default);
    else
        value = str2double(d.Default);
        if ~isscalar(value) || ~isreal(value) || ~isfinite(value)
            d.Type = 'object';
            if ischar(d.Default) || isStringScalar(d.Default)
                vector = NumericParameterVector(d.Default, [], key);
                if ~isempty(vector)
                    d.Default = vector;
                    d.Type = sprintf('vector%d', numel(vector));
                end
            end
        else
            d.Default = value;
            d.Type = 'number';
            if ismember(key,{'N','maxFE','T','Dim','D'}), d.Type = 'positiveInteger'; end
            if ismember(key,{'RMP','CR'}), d.Type = 'probability'; end
        end
    end
    definitions(i) = d;
end
end

function [name,aliases] = publicSetting(key)
% Same complete keys as the GUI batch editor. Preserve absent/derived fields.
name = '';
aliases = {};
switch regexprep(lower(key),'[^a-z0-9]','')
    case {'n','populationsize'}
        name = 'N';
        aliases = {'N','PopulationSize'};
    case 'maxfe'
        name = 'maxFE';
        aliases = {'maxFE'};
    case {'t','tasknum','tasknumber','numberoftasks'}
        name = 'T';
        aliases = {'T','TaskNum','TaskNumber','NumberOfTasks'};
    case {'d','dim','dims','dimension','dimensions','armdimension'}
        name = 'D';
        aliases = {'D','Dim','Dims','Dimension','Dimensions'};
end
end

function alias = shortName(key, label)
% Preserve the stored key. A parenthesized unit or choice is optional
% in named commands, e.g. "Transfer gap (FE per task)" -> TransferGap.
alias = '';
base = strtrim(regexp(char(label), '^[^:(]+', 'match', 'once'));
if isempty(base) || ~contains(label,'('), return; end
short = matlab.lang.makeValidName(strrep(base,'-',''));
if ~strcmp(short, key), alias = short; end
end

function options = operatorChoices(provider, key, value)
% For a live object the declaration is independent of previous overrides.
% Archives are data only. Rebuild checks the saved tokens against a fresh
% catalog object in mto_resolve before calling its setter.
if isa(provider,'handle') && ~isempty(key)
    prop = findprop(provider,key);
    if ~isempty(prop) && prop.HasDefault && ~prop.Dependent
        value = prop.DefaultValue;
    end
end
options = {};
if (ischar(value) && isrow(value) || isStringScalar(value)) && ...
        ~isempty(regexp(char(value),'^[A-Za-z]\w*(/[A-Za-z]\w*)*$','once'))
    options = unique(strsplit(char(value),'/'),'stable');
end
end
