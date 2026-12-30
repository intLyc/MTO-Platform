function definitions = describeParameters(className, parameters, isProblem)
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
    alias = shortName(key);
    if ~isempty(alias), d.Aliases{end+1} = alias; end
    % Existing keys always take precedence over shorthand.
    d.Aliases = setdiff(d.Aliases,keys,'stable');
    d.Default = parameters(i).Value;
    if strcmp(className,'CMO_LKT') && ismember(key,{'F','CR'})
        d.Type = 'vector3';
        d.Default = CMO_LKT.parameterVector(d.Default,key);
    elseif strcmp(alias,'Operator') && ismember(className, ...
            {'AEMEA','EMEA','KR_MTEA','KR_AMTEA','MTEA_HKTS','MO_EMEA'})
        d.Type = 'operators';
        d.Options = {'GA','DE'};
        if strcmp(className,'MO_EMEA'), d.Options = {'SP','NS'}; end
    elseif strcmp(alias,'SourceScope') && ismember(className,{'AMES_RET','AMTES_KG'})
        d.Type = 'choice';
        d.Options = {'latest','active'};
    else
        value = str2double(d.Default);
        if ~isscalar(value) || ~isreal(value) || ~isfinite(value)
            d.Type = 'object';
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

function alias = shortName(key)
% Keep recorded keys, including punctuation converted by makeValidName.
switch key
    case {'Operator_SplitWith__','Operator_splitWith__'}
        alias = 'Operator';
    case 'SourceScope_latest_active_'
        alias = 'SourceScope';
    case {'TransferGap_FEPerTask_','SolverAdaptationGap_FEPerTask_', ...
            'MemoryWindow_FEPerTask_','TransferInterval_generations_', ...
            'Warmup_localGenerations_','RewardScheduling_1_0_', ...
            'GaussianMutationSD_normalized_'}
        alias = extractBefore(key,'_');
    case 'SourceLook_ahead_generations_'
        alias = 'SourceLookahead';
    otherwise
        alias = '';
end
end
