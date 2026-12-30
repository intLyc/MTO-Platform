function selected = selectProblemReferences(refs, problems)
%SELECTPROBLEMREFERENCES Follow a problem slice and rebase its local indices.
selected = [];
if isempty(refs), return; end
groups = cell(1,numel(problems));
for k = 1:numel(problems)
    tasks = refs([refs.Problem] == problems(k));
    if isempty(tasks), continue; end
    [tasks.Problem] = deal(k);
    groups{k} = tasks;
end
selected = [groups{:}];
end
