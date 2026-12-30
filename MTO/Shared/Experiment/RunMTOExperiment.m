function [Data, refs, warnings] = RunMTOExperiment(AlgoObject, ProbObject, Reps, useParallel, resultsNum, saveDec, seeds, saveMeta, verbose)
%RUNMTOEXPERIMENT Shared in-memory runner. Callers own parsing, RNG scope and files.
%% ------------------- Initialize Data -----------------------------------
nProb = numel(ProbObject);
nAlgo = numel(AlgoObject);
Data.Reps = Reps;
Data.Problems = [];
parts = cell(1,nProb);
for prob = 1:nProb
    problem = ProbObject{prob};
    Data.Problems(prob).Name = problem.Name;
    Data.Problems(prob).T = problem.T;
    Data.Problems(prob).M = problem.M;
    if max(Data.Problems(prob).M) > 1
        [tasks, Data.Problems(prob).Optimum] = problem.getReference();
        [tasks.Problem] = deal(prob);
        parts{prob} = tasks;
    end
    Data.Problems(prob).D = problem.D;
    Data.Problems(prob).N = problem.N;
    Data.Problems(prob).Fnc = problem.Fnc;
    Data.Problems(prob).Lb = problem.Lb;
    Data.Problems(prob).Ub = problem.Ub;
    Data.Problems(prob).maxFE = problem.maxFE;
    if ~isempty(parts{prob})
        saved = readTaskReferences(Data.Problems(prob),class(problem));
        extra = referenceOverrides(parts{prob},saved);
        if ~isempty(extra), Data.Problems(prob).ReferenceOverride = extra; end
    end
end
refs = [parts{:}];

Data.Algorithms = [];
for algo = 1:nAlgo
    Data.Algorithms(algo).Name = AlgoObject{algo}.Name;
    Data.Algorithms(algo).Para = AlgoObject{algo}.getParameter();
end
Data.Results = {};
Data.RunTimes = zeros(nProb, nAlgo, Reps);
% Prepare Results as a preallocated struct array to match the saved layout
if saveDec
    emptyResult = struct('Obj', [], 'Dec', [], 'CV', []);
else
    emptyResult = struct('Obj', [], 'CV', []);
end
Results = repmat(emptyResult, [nProb, nAlgo, Reps]);

%% ------------------- Global Seed ---------------------------------------
if saveMeta
    Data.Meta = CreateExperimentMeta(Data, ProbObject, AlgoObject, 'CommandLine', ...
        seeds, useParallel, resultsNum, saveDec);
end

%% ------------------- Run Experiments -----------------------------------
warnings = {};
if useParallel
    workerPaths = ParallelMTOPath(); %#ok<NASGU>
end
for prob = 1:nProb
    % Pass only the current objects to each repetition.
    problem = ProbObject{prob};
    if verbose, disp([' * Problem: ', char(problem.Name)]); end
    for algo = 1:nAlgo
        algorithm = AlgoObject{algo};
        if verbose, disp(['   Algorithm: ', char(algorithm.Name)]); end
        algorithm.Result_Num = resultsNum;
        algorithm.Save_Dec = saveDec;
        algorithm.drawInit(problem);

        histories = cell(1, Reps);
        notices = cell(1, Reps);
        elapsed = zeros(1, Reps);
        % Time each repetition after seeding, including result assignment.
        if useParallel
            parfor rep = 1:Reps
                rng(seeds(rep), 'threefry');
                start = tic;
                [Results(prob,algo,rep), histories{rep}, notices{rep}] = runOne(algorithm, problem, saveMeta);
                elapsed(rep) = toc(start);
            end
        else
            for rep = 1:Reps
                rng(seeds(rep), 'threefry');
                start = tic;
                [Results(prob,algo,rep), histories{rep}, notices{rep}] = runOne(algorithm, problem, saveMeta);
                elapsed(rep) = toc(start);
            end
        end
        Data.RunTimes(prob, algo, :) = elapsed;
        if any(~cellfun(@isempty,notices))
            warnings = unique([warnings,notices{:}],'stable');
        end
        if saveMeta
            history = reshape([histories{:}],1,1,[]);
            if prob == 1 && algo == 1
                Data.Meta.History = history;
            else
                Data.Meta.History(prob,algo,:) = history;
            end
        end
    end
end

if saveMeta
    [Data.Results, Data.Meta.History] = MakeGenEqual(Results, Data.Meta.History);
else
    Data.Results = MakeGenEqual(Results);
end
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

function [out, history, warnings] = runOne(algorithm, problem, saveMeta)
problem.setTasks();
algorithm.reset();
algorithm.run(problem);
history = [];
if saveMeta
    [result, history] = GetExperimentResult(algorithm, problem);
else
    result = algorithm.getResult(problem);
end
out = ConvertExperimentResult(result, max(problem.M) > 1, true);
% MTO_CMD also accepts legacy objects that implement the runner methods.
warnings = {};
if isa(algorithm,'Algorithm'), warnings = algorithm.RunWarnings; end
end
