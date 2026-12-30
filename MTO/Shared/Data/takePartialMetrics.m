function [data, selected] = takePartialMetrics(data, keys)
%TAKEPARTIALMETRICS Detach matching blocks before replacing a complete metric.
[blocks,names] = readPartialMetrics(data);
mask = ismember(names,keys);
% A forced refresh of a mixed comparison must also leave the source
% measurements available for the next split.
if any(mask) && hasMixedSensorHV(data)
    mask = mask & ~strcmp(names,'HV_RefPoint');
end
selected = blocks(mask);
if ~any(mask), return; end
if all(mask)
    data.Meta = rmfield(data.Meta,'PartialMetrics');
else
    data.Meta.PartialMetrics = blocks(~mask);
end
end
