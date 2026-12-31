function extra = TaskReferenceOverrides(tasks,saved)
% A numeric 1.x Optimum cannot distinguish a singleton front from a point,
% or hold a front and a separate HV point. Keep only missing task settings.
extra = {};
for t = 1:numel(tasks)
    r = tasks(t);
    sameFront = isequaln(r.Front,saved(t).Front);
    % An explicit front stays certified even if an export drops Fnc and
    % Meta and the chosen point happens to equal the front maximum.
    sameEvidence = isempty(r.Front) || (strcmp(r.Source,saved(t).Source) && ...
        strcmp(r.HVSource,saved(t).HVSource));
    if sameFront && sameEvidence && strcmp(r.FrontKind,saved(t).FrontKind) && ...
            isequaln(r.HVPoint,saved(t).HVPoint)
        continue;
    end
    % Problem indices may change on a split. Task indices remain local.
    spec = rmfield(r,{'Problem','Name','HVLowerBound'});
    if sameFront, spec = rmfield(spec,'Front'); end
    extra{end+1} = spec; %#ok<AGROW>
end
end
