function info = ReferenceSummary(refs, data)
% Small, JSON-friendly description. Never duplicate a potentially large front.
if nargin < 2, data = []; end
info = struct('DefaultMetric','Obj','Reason','','Tasks',[],'Groups',[],'Warnings',{{}});
if isempty(refs), return; end
[frontIssue,frontMessage] = CheckMetricReference('IGD',refs);
[pointIssue,pointMessage] = CheckMetricReference('HV_RefPoint',refs);
info.CanIGD = isempty(frontIssue);
info.CanHVRefPoint = isempty(pointIssue);
if isempty(frontIssue)
    info.DefaultMetric = 'IGD';
elseif isempty(pointIssue)
    info.DefaultMetric = 'HV_RefPoint';
    info.Reason = frontMessage;
else
    info.DefaultMetric = 'HV';
    info.Reason = [frontMessage ' ' pointMessage];
end
tasks = rmfield(refs,'Front');
suggested = cell(1,numel(refs));
for i = 1:numel(refs)
    r = refs(i);
    [~,reason] = CheckMetricReference('HV_RefPoint',r);
    tasks(i).FrontSize = size(r.Front,1);
    tasks(i).CanIGD = strcmp(r.FrontKind,'known') && ~isempty(r.Front);
    tasks(i).CanHVRefPoint = isempty(reason);
    tasks(i).HVReason = reason;
    tasks(i).FinalFeasible = [];
    tasks(i).InsideHVPoint = [];
    if ~isempty(reason) && ~isempty(r.HVPoint)
        info.Warnings{end+1} = reason;
        % Offer a per-analysis override only for a proven impossible
        % historical box. Keep the stored point and automatic choice intact.
        if ~isempty(data) && any(strcmpi(r.Name,{'MOSCP','MOSCP2'})) && ...
                isequal(r.HVPoint,[80 40]) && ~isempty(r.HVLowerBound) && ...
                ismember(r.HVSource,{'Optimum','Archived HV_RefPoint'})
            suggested{i} = sensorHVPoint(r.Name,data.Problems(r.Problem).D(r.Task)/3);
        end
    elseif strcmp(r.FrontKind,'unknown') && isempty(r.HVPoint)
        info.Warnings{end+1} = sprintf('%s T%d: %s. Supply a verified Front or HVPoint.', ...
            r.Name,r.Task,r.Source);
    end
    if isempty(data) || isempty(r.HVPoint) || ~isfield(data,'Results'), continue; end
    % A missed box can be a legitimate zero. Only a proven impossible box
    % blocks calculation. Exclude infeasible rows from this diagnostic.
    count = 0;
    inside = 0;
    records = data.Results(r.Problem,:,:);
    for j = 1:numel(records)
        record = records(j);
        x = ReadFeasibleMetricFront(record,r.Task,size(record.CV,2));
        count = count + size(x,1);
        inside = inside + sum(all(x < r.HVPoint,2));
    end
    tasks(i).FinalFeasible = count;
    tasks(i).InsideHVPoint = inside;
    if count > inside && isempty(reason)
        info.Warnings{end+1} = sprintf('%s T%d: %d of %d feasible final rows are strictly inside the fixed HV point.', ...
            r.Name,r.Task,inside,count);
    end
end
info.Tasks = tasks;
replace = ~cellfun(@isempty,suggested);
if any(replace)
    rows = refs(replace);
    info.SuggestedReference = struct('Problem',{rows.Problem},'Name',{rows.Name}, ...
        'Task',{rows.Task},'HVPoint',suggested(replace),'Source','MToP sensor default');
end
% Pooling also requires consistent objective order and units. Only
% dimensions and the presence of reference fronts can be checked here.
groups = unique([refs.Problem],'stable');
for i = 1:numel(groups)
    group = refs([refs.Problem] == groups(i));
    [issue,why] = CheckMetricReference('IGD_CMT',group);
    info.Groups(i).Problem = groups(i);
    info.Groups(i).Name = group(1).Name;
    info.Groups(i).SameObjectiveCount = isscalar(unique([group.M]));
    info.Groups(i).CanPoolFront = isempty(issue);
    info.Groups(i).Reason = why;
end
end
