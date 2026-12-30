function info = GetPublicParameterInfo(problems)
% Read current public values and locate parameters exposed by every selected problem.
propertyNames = {'N', 'maxFE', 'T', 'D'};
values = nan(numel(problems), 4);
info.Indices = zeros(numel(problems), 4);
for n = 1:numel(problems)
    problem = problems{n};
    for p = 1:4
        value = problem.(propertyNames{p});
        if ~isempty(value) && all(value == value(1))
            values(n, p) = value(1);
        end
    end
    parameters = problem.getParameter();
    [~, defs] = ExperimentParameters(problem, parameters);
    for i = 1:numel(defs)
        p = find(strcmp(defs(i).PublicKey, propertyNames), 1);
        if isempty(p), continue; end
        value = str2double(parameters{2*i});
        if isscalar(value) && isfinite(value)
            values(n, p) = value;
            info.Indices(n, p) = 2*i;
        end
    end
end
info.Values = nan(1, 4);
info.Editable = false(1, 4);
if isempty(problems), return; end
for p = 1:4
    if all(values(:, p) == values(1, p)), info.Values(p) = values(1, p); end
    info.Editable(p) = all(info.Indices(:, p) > 0);
end
end
