function SetExperimentMetricMenu(app,override,selected)
% Rebuild after loading data or changing the analysis reference. Filter
% cached names too, including results saved by versions without this check.
control = app.EDataTypeDropDown;
data = app.EData;
items = [{'Reps'},app.MetricLoad];
items = [items,setdiff(CachedMetricNames(data),items,'stable')];
tips = {'Performance Metric'};
if ~isempty(data) && any([data.Problems.M]>1)
    refs = ResolveMTOReference(data,override);
    keep = true(size(items));
    reasons = cell(size(items));
    for k = 1:numel(items)
        [issue,reason] = CheckMetricReference(items{k},refs);
        keep(k) = isempty(issue);
        if ~keep(k) && ismember(items{k},{'IGD','HV_RefPoint','HV_CMT'})
            reasons{k} = reason;
        end
    end
    items = items(keep);
    tips = [tips,reasons(~cellfun(@isempty,reasons))];
    info = ReferenceSummary(refs,data);
    if ~isempty(override)
        tips{end+1} = 'Analysis override active. Saved results keep their original references and caches.';
    end
    if all([info.Tasks.CanHVRefPoint])
        tips = [tips,info.Warnings];
    end
    if isscalar(data.Problems) && isscalar(unique([refs.M]))
        items{end+1} = 'Set HV point...';
    end
    items{end+1} = 'Load reference...';
    if ~isempty(override), items{end+1} = 'Clear reference'; end
end
if ~ismember(selected,items), selected = 'Reps'; end
control.ItemsData = {};
control.Items = strrep(items,'_','-');
control.ItemsData = items;
control.Tooltip = tips;
control.UserData = override;
control.Value = selected;
end
