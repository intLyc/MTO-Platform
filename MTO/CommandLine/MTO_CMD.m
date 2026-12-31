function MTOData = MTO_CMD(AlgoCell, ProbCell, varargin)
%% MTO_CMD - Hybrid command-line runner for MToP (preserves original data structure)
% Supports both positional and Name-Value pair style inputs,
% and preserves the original result data layout.
%
% Examples:
%   MTO_CMD({MFEA, MFDE},{CMT1, CMT2})
%   MTO_CMD({MFEA, MFDE},{CMT1, CMT2}, 5, true, 100, false, 'MTOData.mat', 2333)
%   MTO_CMD({MFEA, MFDE},{CMT1, CMT2}, 'Reps', 5, 'Parallel', true)
%   Use Parallel, ResultsNum, SaveDec, SaveName, GlobalSeed and SaveMeta.
%   Legacy names and positional arguments remain available. Both forms
%   record metadata by default. Use 'SaveMeta',false to omit it.

fprintf('** MToP Command-Line Runner\n');
% Direct legacy calls can also start with a path saved by an earlier
% release. Keep the legacy RNG and working-directory behavior.
session = mto_session('path'); %#ok<NASGU>

% Keep legacy parser keys so existing abbreviations remain unambiguous.
% Always draw the default seed, including when the caller supplies one.
default.Reps = 1;
default.Par_Flag = false;
default.Results_Num = 50;
default.Save_Dec = false;
default.Save_Meta = true;
default.Save_Name = 'MTOData.mat';
default.Global_Seed = randi(1e6);

%% ------------------- Detect input mode ---------------------------------
nameValue = ~isempty(varargin) && (ischar(varargin{1}) || isStringScalar(varargin{1}));
if ~nameValue
    saveMeta = default.Save_Meta;
    params = cell(1, 6);
    params(1:numel(varargin)) = varargin;
    [Reps, useParallel, resultsNum, saveDec, saveName, globalSeed] = deal(params{:});

    if isempty(Reps), Reps = default.Reps; end
    if isempty(useParallel), useParallel = default.Par_Flag; end
    if isempty(resultsNum), resultsNum = default.Results_Num; end
    if isempty(saveDec), saveDec = default.Save_Dec; end
    if isempty(saveName), saveName = default.Save_Name; end
    if isempty(globalSeed), globalSeed = default.Global_Seed; end
else
    p = inputParser;
    addParameter(p, 'Reps', default.Reps, @(x)isnumeric(x) && x > 0);
    addParameter(p, 'Par_Flag', default.Par_Flag, @(x)islogical(x) || isnumeric(x));
    addParameter(p, 'Results_Num', default.Results_Num, @(x)isnumeric(x) && x > 0);
    addParameter(p, 'Save_Dec', default.Save_Dec, @(x)islogical(x) || isnumeric(x));
    addParameter(p, 'Save_Name', default.Save_Name, @(x)ischar(x) || isstring(x));
    addParameter(p, 'Global_Seed', default.Global_Seed, @(x)isnumeric(x) && isscalar(x));
    addParameter(p, 'Save_Meta', default.Save_Meta, @(x)isscalar(x) && (islogical(x) || isnumeric(x) && ismember(x,[0 1])));
    varargin = mto_run_options(varargin, mto_run_aliases(), p.PartialMatching);
    parse(p, varargin{:});
    saveMeta = p.Results.Save_Meta;
    s = p.Results;
    [Reps, useParallel, resultsNum, saveDec, saveName, globalSeed] = ...
        deal(s.Reps, s.Par_Flag, s.Results_Num, s.Save_Dec, s.Save_Name, s.Global_Seed);
end

%% Run using the original seed sequence and save policy
seeds = ExperimentSeeds(globalSeed, Reps);
AlgoObject = createObjects(AlgoCell);
ProbObject = createObjects(ProbCell);
MTOData = RunMTOExperiment(AlgoObject, ProbObject, Reps, useParallel, ...
    resultsNum, saveDec, seeds, saveMeta, true);
WriteMTOData(MTOData, saveName);
fprintf('** Results saved to "%s"\n', saveName);
end

function objects = createObjects(items)
% Accept external classes on the MATLAB path as well as existing objects.
if ~iscell(items), items = {items}; end
objects = cell(1,length(items));
for k = 1:numel(objects)
    item = items{k};
    if ischar(item) || isStringScalar(item)
        name = strrep(char(item), '-', '_');
        objects{k} = feval(name, strrep(name, '_', '-'));
    else
        objects{k} = item;
    end
end
end
