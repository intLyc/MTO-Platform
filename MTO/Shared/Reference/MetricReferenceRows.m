function rows = MetricReferenceRows(refs, competitive)
% Only genuine fronts are plot overlays. A joint front needs every task.
rows = cell(1,numel(refs));
for i = 1:numel(refs)
    if strcmp(refs(i).FrontKind,'known')
        rows{i} = refs(i).Front;
    else
        rows{i} = zeros(0,refs(i).M);
    end
end
if ~competitive || isempty(refs), return; end
tasks = rows;
groups = unique([refs.Problem],'stable');
rows = cell(1,numel(groups));
for i = 1:numel(groups)
    index = [refs.Problem] == groups(i);
    if any(cellfun(@isempty,tasks(index)))
        rows{i} = zeros(0,size(tasks{find(index,1)},2));
    else
        rows{i} = NondominatedMetricFront(vertcat(tasks{index}));
    end
end
end
