function Data = RunMTOExperiment(AlgoObject, ProbObject, Reps, Par_Flag, Results_Num, Save_Dec, seeds, Save_Meta, verbose)
%RUNMTOEXPERIMENT Shared in-memory runner. Callers own parsing, RNG scope and files.
%% ------------------- Initialize Data -----------------------------------
Data.Reps = Reps;
Data.Problems = [];
for prob = 1:length(ProbObject)
    Data.Problems(prob).Name = ProbObject{prob}.Name;
    Data.Problems(prob).T = ProbObject{prob}.T;
    Data.Problems(prob).M = ProbObject{prob}.M;
    if max(Data.Problems(prob).M) > 1
        Data.Problems(prob).Optimum = ProbObject{prob}.getOptimum();
    end
    Data.Problems(prob).D = ProbObject{prob}.D;
    Data.Problems(prob).N = ProbObject{prob}.N;
    Data.Problems(prob).Fnc = ProbObject{prob}.Fnc;
    Data.Problems(prob).Lb = ProbObject{prob}.Lb;
    Data.Problems(prob).Ub = ProbObject{prob}.Ub;
    Data.Problems(prob).maxFE = ProbObject{prob}.maxFE;
end

Data.Algorithms = [];
for algo = 1:length(AlgoObject)
    Data.Algorithms(algo).Name = AlgoObject{algo}.Name;
    Data.Algorithms(algo).Para = AlgoObject{algo}.getParameter();
end
Data.Results = {};
Data.RunTimes = [];
% Prepare Results as a preallocated struct array to match the saved layout
nProb = length(ProbObject);
nAlgo = length(AlgoObject);
if Save_Dec
    emptyResult = struct('Obj', [], 'Dec', [], 'CV', []);
else
    emptyResult = struct('Obj', [], 'CV', []);
end
Results = repmat(emptyResult, [nProb, nAlgo, Reps]);

%% ------------------- Global Seed ---------------------------------------
if Save_Meta
    Data.Meta = CreateExperimentMeta(Data, ProbObject, AlgoObject, 'CommandLine', ...
        seeds, Par_Flag, Results_Num, Save_Dec);
end

%% ------------------- Run Experiments -----------------------------------
if Par_Flag
    workerPaths = ParallelMTOPath(); %#ok<NASGU>
end
for prob = 1:length(ProbObject)
    if verbose, disp([' * Problem: ', char(ProbObject{prob}.Name)]); end
    % local copies to avoid repeated indexing inside parfor (if needed)
    prob_obj = ProbObject{prob};
    for algo = 1:length(AlgoObject)
        if verbose, disp(['   Algorithm: ', char(AlgoObject{algo}.Name)]); end
        algo_obj = AlgoObject{algo};
        algo_obj.Result_Num = Results_Num;
        algo_obj.Save_Dec = Save_Dec;
        algo_obj.drawInit(prob_obj);

        histories = cell(1, Reps);
        % Measure the same interval on each worker without a pool-wide clock.
        elapsed = zeros(1, Reps);
        if Par_Flag
            parfor rep = 1:Reps
                rng(seeds(rep), 'threefry');
                tstart = tic;
                % note: use prob_obj / algo_obj references (object handles)
                [out, history] = runOne(algo_obj, prob_obj, Save_Meta);
                Results(prob, algo, rep) = out;
                histories{rep} = history;
                elapsed(rep) = toc(tstart);
            end
        else
            for rep = 1:Reps
                rng(seeds(rep), 'threefry');
                tstart = tic;
                [out, history] = runOne(algo_obj, prob_obj, Save_Meta);
                Results(prob, algo, rep) = out;
                histories{rep} = history;
                elapsed(rep) = toc(tstart);
            end
        end
        Data.RunTimes(prob, algo, :) = elapsed;
        if Save_Meta
            history = reshape([histories{:}],1,1,[]);
            if prob == 1 && algo == 1
                Data.Meta.History = history;
            else
                Data.Meta.History(prob,algo,:) = history;
            end
        end
    end
end

if Save_Meta
    [Data.Results, Data.Meta.History] = MakeGenEqual(Results, Data.Meta.History);
else
    Data.Results = MakeGenEqual(Results);
end
end

function [out, history] = runOne(algorithm, problem, saveMeta)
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
end
