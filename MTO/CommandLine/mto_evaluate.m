function [F, C, CV] = mto_evaluate(problem, X, task, options)
%MTO_EVALUATE Evaluate rows in real space, or map normalized rows once.
%   [F,C,CV] = mto_evaluate(P,X,1,'Space','Normalized');
%   C <= 0 means feasible. The caller owns its own FE counter and RNG.
arguments
    problem
    X {mustBeNumeric,mustBeReal,mustBeFinite}
    task = 1
    options.Space {mustBeMember(options.Space,{'Real','Normalized'})} = 'Real'
end
[lb,ub] = mto_bounds(problem,task);
if ~ismatrix(X) || size(X,2) ~= problem.D(task)
    error('MToP:DecisionShape','Expected %d columns for task %d.',problem.D(task),task);
end
root = fileparts(fileparts(mfilename('fullpath')));
if ~strcmp(which('Problem'),fullfile(root,'Problems','Problem.m')) || ...
        ~strcmp(which('EvaluateApplicationTask'),fullfile(root,'Shared','Application','EvaluateApplicationTask.m'))
    previous = path;
    cleanup = onCleanup(@() path(previous));
    addpath(genpath(root));
end
X = double(X);
if strcmp(options.Space,'Normalized'), X = X .* (ub - lb) + lb; end
[F,C] = problem.evaluate(X,task);
if nargout > 2, CV = sum(max(0,C),2); end
end
