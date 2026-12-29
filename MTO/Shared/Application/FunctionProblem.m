classdef FunctionProblem < Problem
%FUNCTIONPROBLEM Adapt real-space objective handles to the Problem lifecycle.
%   Use mto_problem to construct a single task or an array of tasks.

properties (SetAccess = private)
    Tasks
    Constrained = false
    Version = ''
    InputFiles = {}
end

methods
    function obj = FunctionProblem(tasks, options)
        obj@Problem(options.Name);
        obj.Tasks = tasks;
        obj.Version = char(options.Version);
        obj.InputFiles = cellstr(options.InputFiles);
        obj.N = options.N;
        obj.maxFE = options.maxFE;
        obj.setTasks();
    end

    function setTasks(obj)
        % The base constructor calls setTasks before Tasks is assigned.
        if isempty(obj.Tasks), return; end
        obj.T = numel(obj.Tasks);
        obj.M = [obj.Tasks.M];
        obj.D = arrayfun(@(t)numel(t.Lb),obj.Tasks);
        obj.Lb = {obj.Tasks.Lb};
        obj.Ub = {obj.Tasks.Ub};
        obj.Constrained = any(arrayfun(@(t) ~isempty(t.Constraint),obj.Tasks));
        obj.Fnc = arrayfun(@makeEvaluator,obj.Tasks,'UniformOutput',false);
    end

    function optimum = getOptimum(obj)
        optimum = {obj.Tasks.Optimum};
    end

    function description = describe(obj)
        description.Version = obj.Version;
        description.Inputs = struct('Name',{},'SHA256',{});
        for k = 1:numel(obj.InputFiles)
            file = obj.InputFiles{k};
            [~,name,ext] = fileparts(file);
            description.Inputs(k) = struct('Name',[name ext],'SHA256',MToPFileDigest(file));
        end
        for t = 1:obj.T
            task = obj.Tasks(t);
            description.Tasks(t).Objective = describeFunction(task.Fnc);
            description.Tasks(t).Constraint = describeFunction(task.Constraint);
            description.Tasks(t).Vectorized = task.Vectorized;
        end
    end
end
end

function fn = makeEvaluator(task)
% Capture only the callbacks and evaluation contract, never the whole problem.
objective = task.Fnc;
constraint = task.Constraint;
m = task.M;
vectorized = task.Vectorized;
fn = @(x) EvaluateApplicationTask(x,objective,constraint,m,vectorized);
end

function info = describeFunction(fn)
info = [];
if isempty(fn), return; end
source = functions(fn);
info = struct('Name',func2str(fn),'Type',source.type,'SHA256',MToPFileDigest(source.file));
end
