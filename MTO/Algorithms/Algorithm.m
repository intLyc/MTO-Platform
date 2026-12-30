classdef Algorithm < handle
%ALGORITHM Base for optimizers implementing run(Algo, Prob).
% The solver owns evaluation and progress calls. The runner owns task
% setup, seeds and final result conversion.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

properties
    Name char % Algorithm Name
    FE double = 0 % Function evaluations
    Gen double = 1 % Generations
    FE_Gen double % Latest FE, or one value per generation with KeepAllHistory
    Best cell % Best individual found
    Mean cell % Mean of distribution
    Result struct % Latest generation by default. Streams record TaskHistory instead.
    KeepAllHistory logical = false % Enable before running to index past generations
    Result_Num double = 50 % Convergence Results Num
    Result_Buffer struct % Full results saved only at FE checkpoints
    Result_Buffer_FE double % FE associated with each buffered checkpoint
    Save_Dec logical = false % Save Decision Variables Flag
    Check_Status_Fn = @(varargin)[]
    Draw_Dec logical = false
    Draw_Obj logical = false
    dpd % DrawPopDec Object
    dpo % DrawPopObj Object
end

properties (Transient, Hidden, SetAccess = private)
    RunWarnings = {} % Distinct diagnostics for the current repetition
end

methods
    function Algo = Algorithm(name)
        % Keep display names separate from the class name in the catalog.
        if nargin > 0 && ~isempty(name)
            Algo.Name = name;
        else
            Algo.Name = strrep(class(Algo), '_', '-');
        end
        Algo.reset();
    end

    function reset(Algo)
        Algo.RunWarnings = {};
        Algo.FE = 0;
        Algo.Gen = 1;
        Algo.FE_Gen = [];
        Algo.Best = {};
        Algo.Result = struct('Obj', {}, 'CV', {}, 'Dec', {});
        Algo.Result_Buffer = struct('Obj', {}, 'CV', {}, 'Dec', {}, 'PopSize', {});
        Algo.Result_Buffer_FE = [];
    end

    function Parameter = getParameter(Algo)
        % Alternating display labels and text values in setter order.
        Parameter = {};
    end

    function setParameter(Algo, Parameter)
        % Accept only text values. Call without assigning an output so
        % subclasses with either historical return convention work.
    end

    function Result = getResult(Algo, Prob)
        % Get the final result after the run
        Result = FinalizeAlgorithmResult(Algo, Prob);
    end

    function drawInit(Algo, Prob)
        if Algo.Draw_Dec
            Algo.dpd = DrawPopDec(Algo, Prob);
        end
        if Algo.Draw_Obj && min(Prob.M) > 1
            Algo.dpo = DrawPopObj(Algo, Prob);
        end
    end

    function varargout = evaluatePopulation(Algo, population, problem, task)
        % Map normalized decisions, evaluate and count actual evaluations.
        % Preserve the subclass's output count and stream budget handling.
        [varargout{1:nargout}] = Algo.Evaluation(population, problem, task);
    end

    function flag = recordAndCheckProgress(Algo, problem, varargin)
        % Call once per iteration, with a population cell for MO results.
        % Preserve the omitted-population form for existing overrides.
        flag = Algo.notTerminated(problem, varargin{:});
    end

    function flag = hasEvaluationBudget(Algo, problem)
        % Query only. A stream task may still need to wait for an event.
        flag = Algo.FE < problem.maxFE;
    end

    function flag = notTerminated(Algo, Prob, Pop)
        % Legacy extension point. The final call records the last results
        % even when the FE budget has already been reached.
        if nargin > 2 && ~isempty(Pop)
            % Update Visualization
            if Algo.Draw_Dec && ~isempty(Algo.dpd)
                Algo.dpd.update(Algo, Prob, Pop);
                drawnow('limitrate');
            end
            if Algo.Draw_Obj && ~isempty(Algo.dpo)
                Algo.dpo.update(Algo, Prob, Pop);
                drawnow('limitrate');
            end
        end

        % Check Termination Condition
        if Algo.FE <= 0
            flag = true;
            return;
        end
        flag = Algo.FE < Prob.maxFE;

        if nargin < 3
            Pop = [];
        end
        % Streams already sample on task-local FE. Avoid a duplicate
        % global history for every active and inactive task at each step.
        if Algo.KeepAllHistory || ~isa(Algo,'StreamAlgorithm')
            RecordAlgorithmResult(Algo, Prob, Pop);
        end
        if Algo.KeepAllHistory
            Algo.FE_Gen(Algo.Gen) = Algo.FE;
        else
            Algo.FE_Gen = Algo.FE;
        end
        Algo.Gen = Algo.Gen + 1;

        drawnow('limitrate');
        Algo.Check_Status_Fn();
    end

    function [Pop, Flag] = Evaluation(Algo, Pop, Prob, t)
        % Pop is a value array. Always use the returned individuals.
        % Re-evaluating a best decision adds one FE, not a population row.
        lenPop = length(Pop);
        D = Prob.D(t);
        Decs = Pop.Decs;
        % Range scaling: x = Dec * (Ub - Lb) + Lb
        % Assumes Ub/Lb are row vectors (1xD) and Decs is (NxD)
        Range = Prob.Ub{t} - Prob.Lb{t};
        Lower = Prob.Lb{t};
        x = Decs(:, 1:D) .* Range + Lower;

        % Re-evaluate the best solution found so far for noisy problems
        reEvalMode = Prob.ReEvalBest && max(Prob.M) == 1;
        if reEvalMode
            EvalDec = [];
            if ~isempty(Algo.Mean) && ~isempty(Algo.Mean{t}) % Evolution Strategy
                EvalDec = Algo.Mean{t};
            elseif ~isempty(Algo.Best) && ~isempty(Algo.Best{t}) % Population-based EA
                EvalDec = Algo.Best{t}.Dec;
            end
            if ~isempty(EvalDec)
                EvalX = EvalDec(1:D) .* Range + Lower;
                x = [x; EvalX]; % Append to end
            else
                reEvalMode = false; % Fallback if no best exists yet
            end
        end

        % Problem Evaluation
        [Objs, Cons] = Prob.evaluate(x, t);
        % Update FE count based on actual evaluations performed
        Algo.FE = Algo.FE + size(x, 1);

        % Update Population
        PopObjs = Objs(1:lenPop, :);
        PopCons = Cons(1:lenPop, :);
        PopCVs = sum(max(0, PopCons), 2);
        for i = 1:lenPop
            Pop(i).Obj = PopObjs(i, :);
            Pop(i).Con = PopCons(i, :);
            Pop(i).CV = PopCVs(i);
        end

        % Update Global Best (Single-objective)
        Flag = false;
        if max(Prob.M) == 1
            % Initialize Best if empty
            if isempty(Algo.Best)
                Algo.Best = cell(1, Prob.T);
            end
            [~, ~, idx] = bestByFeasibility(PopObjs, PopCVs);
            bestInPop = Pop(idx);

            % Update re-evaluated best solution
            if reEvalMode && ~isempty(Algo.Best{t})
                Algo.Best{t}.Dec = EvalDec;
                Algo.Best{t}.Obj = Objs(end, :);
                Algo.Best{t}.Con = Cons(end, :);
                Algo.Best{t}.CV = sum(max(0, Cons(end, :)));
            end

            % Final Comparison
            if isempty(Algo.Best{t})
                Algo.Best{t} = bestInPop;
                Flag = true;
            else
                oldBest = Algo.Best{t};
                candObjs = [bestInPop.Obj; oldBest.Obj];
                candCVs = [bestInPop.CV; oldBest.CV];
                [~, ~, bestIdx] = bestByFeasibility(candObjs, candCVs);
                if bestIdx == 1 % New best found
                    Algo.Best{t} = bestInPop;
                    Flag = true;
                end
            end
        end
    end
end

methods (Access = protected)
    function reportRunWarning(Algo, id, format, varargin)
        % Retain the message on the executing worker, independent of the
        % console language, line wrapping and any subsequent warnings.
        message = sprintf(format,varargin{:});
        if isempty(id)
            warning('%s',message);
        else
            warning(id,'%s',message);
            message = [id ': ' message];
        end
        if ~any(strcmp(Algo.RunWarnings,message))
            Algo.RunWarnings{end+1} = message;
        end
    end
end

methods (Abstract)
    run(Algo, Prob)
end
end
