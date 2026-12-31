function [id, message] = CheckMetricReference(name, refs, spec)
% With outputs, explain an unavailable metric. Without outputs, reject it.
id = '';
message = '';
if nargin < 3, spec = MetricDefinition(name); end
kind = spec.Reference;
if isempty(kind) || isempty(refs), return; end
if spec.Competitive
    for p = unique([refs.Problem])
        group = refs([refs.Problem] == p);
        if numel(unique([group.M])) ~= 1
            id = 'MToP:IncompatibleMetric';
            message = sprintf('%s requires comparable objectives. %s has different task dimensions.',name,group(1).Name);
            break;
        end
        if strcmp(kind,'point') && ~all(cellfun(@(x) isequal(x,group(1).HVPoint),{group.HVPoint}))
            id = 'MToP:IncompatibleMetric';
            message = sprintf('%s needs a common HV point across tasks of %s.',name,group(1).Name);
            break;
        end
    end
end
if isempty(id) && strcmp(kind,'front')
    invalid = ~strcmp({refs.FrontKind},'known') | cellfun(@isempty,{refs.Front});
    if any(invalid)
        id = 'MToP:MissingReference';
        message = sprintf(['%s requires a known Pareto front for %s. ', ...
            'A fixed HV point is insufficient. Supply Reference.Front or use HV.'],name,labels(refs(invalid)));
    end
elseif isempty(id) && strcmp(kind,'point')
    missing = cellfun(@isempty,{refs.HVPoint});
    invalid = arrayfun(@(r) ~isempty(r.HVLowerBound) && ~isempty(r.HVPoint) && ...
        any(r.HVPoint <= r.HVLowerBound),refs);
    if any(missing)
        id = 'MToP:MissingReference';
        message = sprintf('%s requires Reference.HVPoint for %s. You can also use HV.',name,labels(refs(missing)));
    end
    if any(invalid)
        id = 'MToP:InvalidReference';
        bounds = arrayfun(@(r) sprintf('%s T%d (%s, lower bounds %s)',r.Name,r.Task, ...
            mat2str(r.HVPoint,8),mat2str(r.HVLowerBound,8)),refs(invalid),'UniformOutput',false);
        message = strtrim(sprintf(['%s %s cannot have positive volume for %s. ', ...
            'The fixed point must exceed the objective lower bounds. Supply Reference.HVPoint or use HV.'], ...
            message,name,strjoin(bounds,', ')));
    end
end
if nargout == 0 && ~isempty(id), error(id,'%s',message); end
end

function text = labels(items)
names = arrayfun(@(r) sprintf('%s T%d',r.Name,r.Task),items,'UniformOutput',false);
text = strjoin(names,', ');
end
