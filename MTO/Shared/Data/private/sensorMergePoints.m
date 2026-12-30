function [points, legacy] = sensorMergePoints(problem)
%SENSORMERGEPOINTS Recognize only the two built-in sensor protocols.
% User-defined points and other problems keep strict Optimum matching.
points = {};
legacy = false;
if ~all(isfield(problem,{'Name','T','M','D','Lb','Ub','Optimum'})) || ...
        ~any(strcmpi(problem.Name,{'MOSCP','MOSCP2'})) || ...
        ~iscell(problem.Optimum) || numel(problem.Optimum) ~= problem.T || ...
        ~isnumeric(problem.D) || numel(problem.D) ~= problem.T || ...
        isempty(problem.M) || ~isnumeric(problem.M) || any(problem.M(:) ~= 2) || ...
        ~iscell(problem.Lb) || ~iscell(problem.Ub) || ...
        numel(problem.Lb) ~= problem.T || numel(problem.Ub) ~= problem.T
    return;
end
for t = 1:problem.T
    d = problem.D(t);
    if ~isfinite(d) || d < 3 || mod(d,3) || ~isnumeric(problem.Lb{t}) || ...
            ~isnumeric(problem.Ub{t}) || numel(problem.Lb{t}) ~= d || numel(problem.Ub{t}) ~= d || ...
            any(problem.Lb{t}(3:3:end) ~= 0.1) || any(problem.Ub{t}(3:3:end) ~= 0.25)
        return;
    end
    if isfield(problem,'Fnc') && iscell(problem.Fnc) && numel(problem.Fnc) >= t && ...
            isa(problem.Fnc{t},'function_handle') && ~contains(func2str(problem.Fnc{t}),'MOSCP_func(')
        return;
    end
end
current = arrayfun(@(d) sensorHVPoint(problem.Name,d/3),problem.D,'UniformOutput',false);
historical = repmat({[80 40]},size(current));
if isequal(current,historical), return; end
legacy = isequal(problem.Optimum,historical);
if legacy || isequal(problem.Optimum,current), points = current; end
end
