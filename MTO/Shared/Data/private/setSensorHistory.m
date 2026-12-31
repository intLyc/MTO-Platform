function data = setSensorHistory(data,mask)
% Mixed rows use the current point for all competitors. Retain one bit per
% record only while necessary to restore the original point on a split.
if isfield(data,'Meta') && isstruct(data.Meta) && isfield(data.Meta,'LegacySensorHV')
    data.Meta = rmfield(data.Meta,'LegacySensorHV');
end
for p = find(any(reshape(mask,size(mask,1),[]),2)).'
    points = sensorMergePoints(data.Problems(p));
    if isempty(points)
        mask(p,:,:) = false;
    elseif all(mask(p,:,:),'all')
        data.Problems(p).Optimum = repmat({[80 40]},size(points));
        mask(p,:,:) = false;
    else
        data.Problems(p).Optimum = points;
    end
end
if any(mask(:)), data.Meta.LegacySensorHV = mask; end
end
