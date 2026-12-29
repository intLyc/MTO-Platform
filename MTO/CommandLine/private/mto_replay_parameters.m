function [params,defaults] = mto_replay_parameters(item)
% Restore finite scalars and supported vectors. Other settings must match
% installed defaults, which are checked after construction and before run.
params = struct();
defaults = {};
for j = 1:numel(item.Parameters)
    param = item.Parameters(j);
    if ~isvarname(param.Key) || isfield(params,param.Key) || ismember(param.Key,defaults)
        error('MToP:ReplayParameter','Invalid or duplicate parameter in %s.',item.Name);
    end
    if strcmp(item.Class,'CMO_LKT') && ismember(param.Key,{'F','CR'})
        params.(param.Key) = CMO_LKT.parameterVector(param.Value,param.Key);
        continue;
    end
    value = str2double(param.Value);
    if isscalar(value) && isreal(value) && isfinite(value)
        params.(param.Key) = value;
    elseif ischar(param.Value) && isrow(param.Value) && ...
            (~isempty(regexp(param.Value,'^[a-zA-Z]+(/[a-zA-Z]+)*$','once')) || ...
            all(isfinite(str2double(strsplit(strtrim(param.Value))))))
        defaults{end+1} = param.Key;
    else
        error('MToP:ReplayParameter','Cannot safely reconstruct %s.%s.',item.Name,param.Key);
    end
end
end
