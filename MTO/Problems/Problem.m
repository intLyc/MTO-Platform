classdef Problem < handle
%PROBLEM Base for task sets. Implement setTasks(Prob) to fill dimensions,
% bounds and evaluators. Construction calls setTasks before the subclass
% constructor returns. The runner calls it again for each repetition.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

properties (Constant)
    defaultT = 50 % Default tasks number
    defaultD = 50 % Default dimension for each task
    defaultN = 100 % Default population size for each task
end

properties
    Name char % Display name

    T double % Tasks number
    N double % Population size for each task
    M double % Objective number for each task
    D double % Dimension for each task
    maxFE double % Maximum evaluations

    Fnc cell % Function handle for each task
    Lb cell % Lower Bound for each task
    Ub cell % Upper Bound for each task

    Bounded logical = true % Is the problem bounded
    ReEvalBest logical = false % Re-evaluate the best solution
end

properties (Hidden)
    RequiredMex cell = {} % Native benchmark dependencies supplied by the task builder
end

properties (Access = private)
    ReferenceOverride = [] % Runtime analysis settings, separate from MTOData
end

methods (Abstract)
    setTasks(Prob)
end

methods
    function Prob = Problem(name, varargin)
        if nargin > 0 && ~isempty(name)
            Prob.Name = char(name);
        else
            Prob.Name = strrep(class(Prob), '_', '-');
        end
        Prob.M = 1;
        Prob.N = Prob.defaultN;
        % Let a benchmark restore an instance before its first task setup.
        Prob.setTasks(varargin{:});
    end

    function RunPara = getRunParameter(Prob)
        RunPara = {'N: Each Task Population Size', num2str(Prob.N), ...
                'maxFE: All Task Maximum Evaluations', num2str(Prob.maxFE)};
    end

    function Prob = setRunParameter(Prob, RunPara)
        Prob.N = str2double(RunPara{1});
        Prob.maxFE = str2double(RunPara{2});
        Prob.setTasks();
    end

    function Parameter = getParameter(Prob)
        % Alternating display labels and text values in setter order.
        Parameter = Prob.getRunParameter();
    end

    function Prob = setParameter(Prob, Parameter)
        % Accept only the text values. setRunParameter also rebuilds tasks.
        Prob.setRunParameter(Parameter);
    end

    function setReference(Prob, reference)
        % Replace or clear the analysis settings without freezing other tasks.
        if isempty(reference)
            Prob.ReferenceOverride = [];
            return;
        end
        if max(Prob.M) <= 1
            error('MToP:InvalidReference','Only multi-objective problems accept a reference.');
        end
        [~, spec] = ApplyMTOReference(readTaskReferences(Prob), reference);
        Prob.ReferenceOverride = spec;
    end

    function [refs, optimum] = getReference(Prob)
        % Resolve a snapshot once, even for stochastic reference providers.
        % The optional second output is the numeric 1.x archive representation.
        [refs, optimum] = readTaskReferences(Prob);
        refs = ApplyMTOReference(refs, Prob.ReferenceOverride);
        if nargout < 2 || (isempty(Prob.ReferenceOverride) && ismethod(Prob, 'getOptimum'))
            return;
        end
        optimum = cell(1,Prob.T);
        for t = 1:Prob.T
            if strcmp(refs(t).FrontKind,'known') && size(refs(t).Front,1)>1
                optimum{t} = refs(t).Front;
            elseif ~isempty(refs(t).HVPoint)
                optimum{t} = refs(t).HVPoint;
            else
                % A certified singleton loses its type in a numeric 1.x cell.
                % Keep it in the analysis configuration, never as a fake HV point.
                optimum{t} = zeros(0,refs(t).M);
            end
        end
    end

    function [Objs, Cons] = evaluate(Prob, x, t)
        % Real-space N-by-D(t) rows in, N-by-M(t) objectives and N-by-C
        % constraints out. Feasible rows satisfy Cons <= 0. The optimizer
        % owns FE accounting. External callers may use mto_evaluate.
        if Prob.Bounded
            x = max(min(x, Prob.Ub{t}), Prob.Lb{t});
        end
        [Objs, Cons] = Prob.Fnc{t}(x);
    end
end
end
