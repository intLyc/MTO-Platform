function [descriptions, refs] = DescribeExperimentProblems(problems, commandLine)
%DESCRIBEEXPERIMENTPROBLEMS Snapshot the live references and 1.x problem fields.
% Preserve field order for both Experiment and the command-line runner.
fields = {'Name', 'T', 'M', 'D', 'N', 'Fnc', 'Lb', 'Ub', 'maxFE'};
if nargin >= 2 && commandLine
    fields = [fields(1:3), {'Optimum'}, fields(4:end)];
else
    fields{end+1} = 'Optimum';
end
descriptions = repmat(struct(), 1, numel(problems));
parts = cell(1, numel(problems));
for p = 1:numel(problems)
    problem = problems{p};
    for k = 1:numel(fields)
        key = fields{k};
        if strcmp(key, 'Optimum')
            if max(descriptions(p).M) > 1
                [tasks, descriptions(p).Optimum] = problem.getReference();
                [tasks.Problem] = deal(p);
                parts{p} = tasks;
            end
        else
            descriptions(p).(key) = problem.(key);
        end
    end
    if ~isempty(parts{p})
        saved = readTaskReferences(descriptions(p), class(problem));
        extra = referenceOverrides(parts{p}, saved);
        if ~isempty(extra), descriptions(p).ReferenceOverride = extra; end
    end
end
if nargout > 1, refs = [parts{:}]; end
end

function extra = referenceOverrides(tasks,saved)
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
