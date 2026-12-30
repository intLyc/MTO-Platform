function SetExperimentMetricMenu(app,override,selected)
% Rebuild after loading data or changing the analysis reference. Filter
% cached names too, including results saved by versions without this check.
control = app.EDataTypeDropDown;
data = app.EData;
items = [{'Reps'},app.MetricLoad];
items = [items,setdiff(CachedMetricNames(data),items,'stable')];
tips = {};
if ~isempty(data) && any([data.Problems.M]>1) && any([data.Problems.M]<=1)
    % Front metrics require multi-objective tasks throughout the selection.
    items = items(cellfun(@(name) isempty(ReferenceRequirement(name)),items));
    tips = {'Split by problem to view Pareto metrics.'};
elseif ~isempty(data) && any([data.Problems.M]>1)
    refs = ResolveMTOReference(data,override);
    keep = true(size(items));
    for k = 1:numel(items)
        keep(k) = isempty(CheckMetricReference(items{k},refs));
    end
    % Use the menu checks only. mto_reference provides per-task diagnostics
    % and can inspect final populations for HV coverage on demand.
    hidden = items(~keep);
    items = items(keep);
    if ~isempty(override)
        tips{end+1} = 'Custom reference active.';
    end
    if ismember('IGD',hidden)
        tips{end+1} = 'IGD needs a known Pareto front.';
    end
    if ismember('HV_RefPoint',hidden)
        tips{end+1} = 'HV-RefPoint needs a valid reference point.';
    end
    if ismember('HV_CMT',hidden) && numel(tips) < 3
        tips{end+1} = 'CMT metrics need matching objective counts.';
    end
    if isscalar(data.Problems) && isscalar(unique([refs.M]))
        items{end+1} = 'Set HV point...';
    end
    items{end+1} = 'Load reference...';
    if ~isempty(override), items{end+1} = 'Clear reference'; end
end
if isempty(tips), tips = {'Select a performance metric.'}; end
if ~ismember(selected,items), selected = 'Reps'; end
control.ItemsData = {};
control.Items = strrep(items,'_','-');
control.ItemsData = items;
control.Tooltip = tips;
control.UserData = override;
control.Value = selected;
end
