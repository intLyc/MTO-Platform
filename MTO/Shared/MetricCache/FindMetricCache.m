function [value,index] = FindMetricCache(data,name,refs)
% All routes, including a derived metric reading its base, check eligibility
% before a lookup. An unverifiable cache is left in the source archive.
value = [];
index = [];
spec = MetricDefinition(name);
CheckMetricReference(name,refs,spec);
if ~isfield(data,'Metrics') || isempty(data.Metrics), return; end
index = find(strcmp({data.Metrics.Name},name),1);
if isempty(index), return; end
candidate = LegacyMetricResult(data.Metrics(index).Result,name);
kind = spec.Reference;
if isempty(kind) || isempty(refs)
    value = candidate;
    return;
end
if (strcmp(kind,'front') && ~isempty(spec.Base)) || strcmp(kind,'point')
    stamp = MetricProvenance(data,name);
    if isstruct(stamp) && isfield(stamp,'Reference') && startsWith(stamp.Reference,'SHA256 ')
        if ~strcmp(stamp.Reference,ReferenceIdentity(refs,name)), return; end
        if isfield(candidate,'ParetoData')
            candidate.ParetoData.Optimum = MetricReferenceRows(refs,spec.Competitive);
        end
        value = candidate;
        return;
    end
    % A 1.x task average does not carry its own front. The original IGD
    % entry can verify the task references without rerunning the metric.
    if strcmp(spec.Aggregate,'taskMean') && ~isempty(spec.Base)
        base = FindMetricCache(data,spec.Base,refs);
        if ~isempty(base) && matchesTaskAverage(data,base,candidate)
            value = candidate;
        end
        return;
    end
    % A legacy HV_RefPoint cached the full Optimum, including a lone point.
    if ~strcmp(kind,'point') || ~isfield(candidate,'ParetoData') || ...
            ~isfield(candidate.ParetoData,'Optimum'), return; end
    old = candidate.ParetoData.Optimum;
    if ~iscell(old) || numel(old) ~= numel(refs), return; end
    for k = 1:numel(refs)
        if ~isequaln(max(old{k},[],1),refs(k).HVPoint), return; end
    end
end
if strcmp(kind,'front') || isfield(candidate,'ParetoData')
    rows = MetricReferenceRows(refs,spec.Competitive);
    if strcmp(kind,'front')
        if ~isfield(candidate,'ParetoData') || ~isfield(candidate.ParetoData,'Optimum') || ...
                ~isequaln(candidate.ParetoData.Optimum(:),rows(:)), return; end
    else
        % A historical plot may have labelled a lone HV point as the PF.
        candidate.ParetoData.Optimum = rows;
    end
end
value = candidate;
end

function valid = matchesTaskAverage(data,base,candidate)
% The base may already have been refreshed in this request. Check that
% the old average belongs to these observations before accepting it.
valid = false;
if ~isfield(data,'Problems') || ~IsMetricResult(base) || ~IsMetricResult(candidate), return; end
edges = [0,cumsum([data.Problems.T])];
if size(candidate.TableData,1) ~= numel(data.Problems) || size(base.TableData,1) ~= edges(end)
    return;
end
for p = 1:numel(data.Problems)
    rows = edges(p)+1:edges(p+1);
    if ~isequaln(mean(base.TableData(rows,:,:),1),candidate.TableData(p,:,:)), return; end
    if isfield(candidate,'ConvergeData')
        if ~isfield(base,'ConvergeData') || ...
                ~isequaln(mean(base.ConvergeData.Y(rows,:,:,:),1),candidate.ConvergeData.Y(p,:,:,:))
            return;
        end
    end
end
valid = true;
end
