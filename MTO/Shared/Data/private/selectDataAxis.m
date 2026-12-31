function data = selectDataAxis(input,dimension,index)
%SELECTDATAAXIS Slice raw observations, descriptors and source coordinates.
% Decision restoration and metric processing are handled by the caller.
data = input;
if isfield(data,'Metrics'), data = rmfield(data,'Metrics'); end
indices = {':',':',':'};
indices{dimension} = index;
data.Results = input.Results(indices{:});
data.RunTimes = input.RunTimes(indices{:});
switch dimension
    case 1, data.Problems = input.Problems(index);
    case 2, data.Algorithms = input.Algorithms(index);
    case 3, data.Reps = numel(index);
end
data = ProcessDataMeta({input},data,'split',dimension,index);
if hasMixedSensorHV(input)
    data = setSensorHistory(data,input.Meta.LegacySensorHV(indices{:}));
end
end
