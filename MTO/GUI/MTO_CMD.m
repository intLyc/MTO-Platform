function MTOData = MTO_CMD(AlgoCell, ProbCell, varargin)
%% MTO_CMD - Hybrid command-line runner for MToP (preserves original data structure)
% Supports both positional and Name-Value pair style inputs,
% and preserves the original result data layout.
%
% Examples:
%   MTO_CMD({MFEA, MFDE},{CMT1, CMT2})
%   MTO_CMD({MFEA, MFDE},{CMT1, CMT2}, 5, true, 100, false, 'MTOData.mat', 2333)
%   MTO_CMD({MFEA, MFDE},{CMT1, CMT2}, 'Reps', 5, 'Par_Flag', true)

fprintf('** MToP Command-Line Runner\n');

%% ------------------- Default values -------------------------------------
default.Reps = 1;
default.Par_Flag = false;
default.Results_Num = 50;
default.Save_Dec = false;
default.Save_Name = 'MTOData.mat';
default.Global_Seed = randi(1e6);

%% ------------------- Detect input mode ---------------------------------
if ~isempty(varargin) && ischar(varargin{1})
    mode = 'namevalue';
else
    mode = 'positional';
end

%% ------------------- Parse input ---------------------------------------
if strcmp(mode, 'positional')
    args = varargin;
    params = cell(1, 6);
    n = numel(args);
    params(1:n) = args;
    [Reps, Par_Flag, Results_Num, Save_Dec, Save_Name, Global_Seed] = deal(params{:});

    if isempty(Reps), Reps = default.Reps; end
    if isempty(Par_Flag), Par_Flag = default.Par_Flag; end
    if isempty(Results_Num), Results_Num = default.Results_Num; end
    if isempty(Save_Dec), Save_Dec = default.Save_Dec; end
    if isempty(Save_Name), Save_Name = default.Save_Name; end
    if isempty(Global_Seed), Global_Seed = default.Global_Seed; end
else
    p = inputParser;
    addParameter(p, 'Reps', default.Reps, @(x)isnumeric(x) && x > 0);
    addParameter(p, 'Par_Flag', default.Par_Flag, @(x)islogical(x) || isnumeric(x));
    addParameter(p, 'Results_Num', default.Results_Num, @(x)isnumeric(x) && x > 0);
    addParameter(p, 'Save_Dec', default.Save_Dec, @(x)islogical(x) || isnumeric(x));
    addParameter(p, 'Save_Name', default.Save_Name, @(x)ischar(x) || isstring(x));
    addParameter(p, 'Global_Seed', default.Global_Seed, @(x)isnumeric(x) && isscalar(x));
    parse(p, varargin{:});
    s = p.Results;
    [Reps, Par_Flag, Results_Num, Save_Dec, Save_Name, Global_Seed] = ...
        deal(s.Reps, s.Par_Flag, s.Results_Num, s.Save_Dec, s.Save_Name, s.Global_Seed);
end

%% ------------------- Normalize input -----------------------------------
if ~isa(AlgoCell, 'cell'), AlgoCell = {AlgoCell}; end
if ~isa(ProbCell, 'cell'), ProbCell = {ProbCell}; end

%% ------------------- Create objects (keeps original eval behavior) -----
AlgoObject = cell(1, length(AlgoCell));
for algo = 1:length(AlgoCell)
    if isa(AlgoCell{algo}, 'char')
        AlgoCell{algo} = strrep(AlgoCell{algo}, '-', '_');
        eval(['algo_obj = ', AlgoCell{algo}, '(''', strrep(AlgoCell{algo}, '_', '-'), ''');']);
    else
        algo_obj = AlgoCell{algo};
    end
    AlgoObject{algo} = algo_obj;
end

ProbObject = cell(1, length(ProbCell));
for prob = 1:length(ProbCell)
    if isa(ProbCell{prob}, 'char')
        ProbCell{prob} = strrep(ProbCell{prob}, '-', '_');
        eval(['prob_obj = ', ProbCell{prob}, '(''', strrep(ProbCell{prob}, '_', '-'), ''');']);
    else
        prob_obj = ProbCell{prob};
    end
    ProbObject{prob} = prob_obj;
end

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
seeds = (0:Reps - 1) + Global_Seed;

%% ------------------- Run Experiments -----------------------------------
for prob = 1:length(ProbObject)
    disp([' * Problem: ', char(ProbObject{prob}.Name)]);
    % local copies to avoid repeated indexing inside parfor (if needed)
    prob_obj = ProbObject{prob};
    for algo = 1:length(AlgoObject)
        disp(['   Algorithm: ', char(AlgoObject{algo}.Name)]);
        algo_obj = AlgoObject{algo};
        algo_obj.Result_Num = Results_Num;
        algo_obj.Save_Dec = Save_Dec;
        algo_obj.drawInit(prob_obj);

        if Par_Flag
            % Use preallocated Results to allow indexed assignment inside parfor
            par_tool = Par(Reps);
            parfor rep = 1:Reps
                rng(seeds(rep), 'threefry');
                Par.tic
                % note: use prob_obj / algo_obj references (object handles)
                prob_obj.setTasks();
                algo_obj.reset();
                algo_obj.run(prob_obj);
                tmp = algo_obj.getResult(prob_obj);
                out = ConvertResult(tmp, prob_obj); % produce struct
                Results(prob, algo, rep) = out; % assign into preallocated struct array
                par_tool(rep) = Par.toc;
            end
            Data.RunTimes(prob, algo, :) = [par_tool.ItStop] - [par_tool.ItStart];
        else
            t_temp = zeros(1, Reps);
            for rep = 1:Reps
                rng(seeds(rep), 'threefry');
                tstart = tic;
                prob_obj.setTasks();
                algo_obj.reset();
                algo_obj.run(prob_obj);
                tmp = algo_obj.getResult(prob_obj);
                out = ConvertResult(tmp, prob_obj);
                Results(prob, algo, rep) = out;
                t_temp(rep) = toc(tstart);
            end
            Data.RunTimes(prob, algo, :) = t_temp;
        end
    end
end

%% ------------------- Save ----------------------------------------------
Data.Results = MakeCMDGenEqual(Results);
MTOData = Data;
save(Save_Name, 'MTOData');
fprintf('** Results saved to "%s"\n', Save_Name);

end

%% ------------------- Helper: Convert result -----------------------------
function out = ConvertResult(tmp, prob_obj)
% Keep the output fields consistent with Algorithm.getResult.
saveDec = isfield(tmp, 'Dec');
if saveDec
    out = struct('Obj', [], 'Dec', [], 'CV', []);
else
    out = struct('Obj', [], 'CV', []);
end
if isempty(tmp), return; end

% Reserve the full history using the first record's indexed assignment.
% This preserves MATLAB's type and singleton-dimension rules for each field.
nTasks = size(tmp, 1);
nGen = size(tmp, 2);
multiObjective = max(prob_obj.M) > 1;
if multiObjective
    out.Obj = cell(nTasks, 1);
    if saveDec, out.Dec(nTasks, nGen, :, :) = tmp(1).Dec; end
else
    out.Obj(nTasks, nGen, :) = tmp(1).Obj;
    if saveDec, out.Dec(nTasks, nGen, :) = tmp(1).Dec; end
end
out.CV(nTasks, nGen, :) = tmp(1).CV;
for t = 1:nTasks
    if multiObjective
        % The number of objectives can differ between tasks.
        out.Obj{t}(nGen, :, :) = tmp(t, 1).Obj;
    end
    for g = 1:nGen
        if multiObjective
            out.Obj{t}(g, :, :) = tmp(t, g).Obj;
            if saveDec
                out.Dec(t, g, :, :) = tmp(t, g).Dec;
            end
        else
            out.Obj(t, g, :) = tmp(t, g).Obj;
            if saveDec
                out.Dec(t, g, :) = tmp(t, g).Dec;
            end
        end
        out.CV(t, g, :) = tmp(t, g).CV;
    end
end
end

%% ------------------- Helper: Equalize saved generations -----------------
function Results = MakeCMDGenEqual(Results)
% Equalize repetitions without changing the GUI result utility.
for prob = 1:size(Results, 1)
    for algo = 1:size(Results, 2)
        maxGen = 0;
        for rep = 1:size(Results, 3)
            if iscell(Results(prob, algo, rep).Obj)
                Gen = size(Results(prob, algo, rep).Obj{1}, 1);
            else
                Gen = size(Results(prob, algo, rep).Obj, 2);
            end
            maxGen = max(maxGen, Gen);
        end

        for rep = 1:size(Results, 3)
            if iscell(Results(prob, algo, rep).Obj)
                for t = 1:numel(Results(prob, algo, rep).Obj)
                    Gen = size(Results(prob, algo, rep).Obj{t}, 1);
                    for g = Gen + 1:maxGen
                        Results(prob, algo, rep).Obj{t}(g, :, :) = ...
                            Results(prob, algo, rep).Obj{t}(Gen, :, :);
                        Results(prob, algo, rep).CV(t, g, :) = ...
                            Results(prob, algo, rep).CV(t, Gen, :);
                        if isfield(Results, 'Dec')
                            Results(prob, algo, rep).Dec(t, g, :, :) = ...
                                Results(prob, algo, rep).Dec(t, Gen, :, :);
                        end
                    end
                end
            else
                Gen = size(Results(prob, algo, rep).Obj, 2);
                for g = Gen + 1:maxGen
                    Results(prob, algo, rep).Obj(:, g, :) = ...
                        Results(prob, algo, rep).Obj(:, Gen, :);
                    Results(prob, algo, rep).CV(:, g, :) = ...
                        Results(prob, algo, rep).CV(:, Gen, :);
                    if isfield(Results, 'Dec')
                        Results(prob, algo, rep).Dec(:, g, :) = ...
                            Results(prob, algo, rep).Dec(:, Gen, :);
                    end
                end
            end
        end
    end
end
end
