function [X, F, info] = mto_solve(algorithm, source, varargin)
%MTO_SOLVE Optimize a function, task array, Problem object or benchmark.
%   [x,f,info] = mto_solve('DE',@(X)sum(X.^2,2),[-1 -1],[1 1],'maxFE',500);
%   [X,F,info] = mto_solve('MFEA',tasks,'N',20,'GlobalSeed',1);
%   [X,F,info] = mto_solve('NSGA_II',cost,lb,ub,'M',2);
%   GlobalSeed, ResultsNum and SaveName also accept Global_Seed, Results_Num
%   and Save_Name. A solve always retains decisions and run metadata.
%   One solve returns real decisions. Multiple tasks return one cell each.
%   Multi-objective outputs contain feasible nondominated rows. For a
%   single objective check info.Feasible before using an infeasible best.
%   info.Warnings lists planning and solver diagnostics. Multi-objective
%   solves also return the task references used for analysis in info.Reference.
session = mto_session(); %#ok<NASGU>
bounds = {};
if isa(source,'function_handle')
    if numel(varargin) < 2, error('MToP:Bounds','Supply lower and upper bounds.'); end
    bounds = varargin(1:2);
    varargin(1:2) = [];
end
if mod(numel(varargin),2) ~= 0, error('MToP:Options','Expected name-value pairs.'); end
varargin = mto_run_options(varargin, mto_run_aliases({'Global_Seed','Results_Num','Save_Name'}));
keys = varargin(1:2:end);
if ~all(cellfun(@(s)ischar(s) && isrow(s) || isStringScalar(s),keys))
    error('MToP:Options','Use text option names.');
end
keys = lower(string(keys));
if numel(unique(keys)) ~= numel(keys), error('MToP:Options','Duplicate option.'); end
run = ismember(keys,["global_seed","results_num","verbose","save_name","overwrite"]);
runArgs = varargin(repelem(run,2));
probArgs = varargin(repelem(~run,2));
if isa(source,'Problem')
    if ~isempty(probArgs), error('MToP:ProblemOptions','Set options on the supplied Problem object.'); end
    problem = source;
else
    problem = mto_problem(source,bounds{:},probArgs{:});
end
if iscell(algorithm) || ~ischar(algorithm) && ~isscalar(algorithm)
    error('MToP:SingleSolve','Use mto_run to compare algorithms.');
end
[data,plan] = mto_run(algorithm,problem,'Reps',1,'Save_Dec',true,runArgs{:});
record = data.Results(1);
history = data.Meta.History(1);
X = cell(1,problem.T);
F = cell(1,problem.T);
info.FE = history.StopFE;
info.RunTime = data.RunTimes;
info.History = history;
info.History.Obj = record.Obj;
info.History.CV = record.CV;
info.History.Dec = record.Dec;
info.Meta = data.Meta;
info.Warnings = plan.Warnings;
if isfield(plan,'Reference'), info.Reference = plan.Reference; end
info.Feasible = false(1,problem.T);
for t = 1:problem.T
    d = problem.D(t);
    if iscell(record.Obj)
        f = reshape(record.Obj{t}(end,:,:),[],problem.M(t));
        x = reshape(record.Dec(t,end,:,1:d),[],d);
        cv = reshape(record.CV(t,end,:),[],1);
        if ~isempty(history.FinalPopulationSize)
            n = history.FinalPopulationSize(t);
            f = f(1:n,:); x = x(1:n,:); cv = cv(1:n);
        end
        keep = cv <= 0 & all(isfinite(f),2);
        if any(keep), keep(keep) = sortNondominated(f(keep,:),1) == 1; end
        X{t} = x(keep,:);
        F{t} = f(keep,:);
    else
        f = record.Obj(t,end);
        cv = record.CV(t,end);
        x = reshape(record.Dec(t,end,1:d),1,[]);
        X{t} = x;
        F{t} = f;
    end
    info.FinalPopulation(t) = struct('X',x,'F',f,'CV',cv);
    info.Feasible(t) = any(cv <= 0 & all(isfinite(f),2));
end
if problem.T == 1, X = X{1}; F = F{1}; end
end
