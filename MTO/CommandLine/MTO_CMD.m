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
Save_Meta = false;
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
    addParameter(p, 'Save_Meta', false, @(x)isscalar(x) && (islogical(x) || isnumeric(x) && ismember(x,[0 1])));
    parse(p, varargin{:});
    Save_Meta = p.Results.Save_Meta;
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

%% Run using the original seed sequence and save policy
seeds = (0:Reps - 1) + Global_Seed;
MTOData = RunMTOExperiment(AlgoObject, ProbObject, Reps, Par_Flag, ...
    Results_Num, Save_Dec, seeds, Save_Meta, true);
WriteMTOData(MTOData, Save_Name);
fprintf('** Results saved to "%s"\n', Save_Name);

end
