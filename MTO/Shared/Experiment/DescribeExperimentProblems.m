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
        bounds = {parts{p}.HVLowerBound};
        if ~isequaln(bounds,{saved.HVLowerBound})
            descriptions(p).HVLowerBound = bounds;
        end
        extra = TaskReferenceOverrides(parts{p}, saved);
        if ~isempty(extra), descriptions(p).ReferenceOverride = extra; end
    end
end
if nargout > 1, refs = [parts{:}]; end
end
