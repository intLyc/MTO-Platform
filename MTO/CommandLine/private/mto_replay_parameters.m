function [params,defaults] = mto_replay_parameters(item)
% Restore declared settings. Other parameter types must match
% installed defaults, which are checked after construction and before run.
params = struct();
defaults = {};
defs = describeParameters(item.Class,item.Parameters);
for j = 1:numel(item.Parameters)
    param = item.Parameters(j);
    if ~isvarname(param.Key) || isfield(params,param.Key) || ismember(param.Key,defaults)
        error('MToP:ReplayParameter','Invalid or duplicate parameter in %s.',item.Name);
    end
    if ismember(defs(j).Type,{'operators','choice'})
        params.(param.Key) = mto_parameter_choice(item.Class,defs(j),param.Value);
    elseif ~strcmp(defs(j).Type,'object')
        params.(param.Key) = defs(j).Default;
    elseif ischar(param.Value) && isrow(param.Value) && ...
            (~isempty(regexp(param.Value,'^[a-zA-Z]+(/[a-zA-Z]+)*$','once')) || ...
            all(isfinite(str2double(strsplit(strtrim(param.Value))))))
        defaults{end+1} = param.Key;
    else
        error('MToP:ReplayParameter','Cannot safely reconstruct %s.%s.',item.Name,param.Key);
    end
end
end
