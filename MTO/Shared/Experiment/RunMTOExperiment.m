function [Data, refs, warnings] = RunMTOExperiment(AlgoObject, ProbObject, Reps, useParallel, resultsNum, saveDec, seeds, saveMeta, verbose)
%RUNMTOEXPERIMENT Shared in-memory runner. Callers own parsing, RNG scope and files.
%% ------------------- Initialize Data -----------------------------------
nProb = numel(ProbObject);
nAlgo = numel(AlgoObject);
Data.Reps = Reps;
[Data.Problems, refs] = DescribeExperimentProblems(ProbObject, true);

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

function [out, history, warnings] = runOne(algorithm, problem, saveMeta)
% The caller already seeded this repetition before starting its timer.
history = [];
if saveMeta
    [result, history] = parRun(algorithm, problem, -1);
else
    result = parRun(algorithm, problem, -1);
end
out = ConvertExperimentResult(result, max(problem.M) > 1, true);
% MTO_CMD also accepts legacy objects that implement the runner methods.
warnings = {};
if isa(algorithm,'Algorithm'), warnings = algorithm.RunWarnings; end
end
