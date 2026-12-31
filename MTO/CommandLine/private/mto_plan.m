function [plan, algorithms, problems] = mto_plan(algo, prob, varargin)
% Prepare once for validation or execution. Never evaluate a supplied objective here.
parser = inputParser;
parser.PartialMatching = false;
positive = @(x) isnumeric(x) && isscalar(x) && isreal(x) && isfinite(x) && x > 0 && x == fix(x);
flag = @(x) isscalar(x) && (islogical(x) || isnumeric(x) && ismember(x,[0 1]));
addParameter(parser,'Reps',1,positive);
addParameter(parser,'Results_Num',50,positive);
addParameter(parser,'Global_Seed',2333);
addParameter(parser,'Par_Flag',false,flag);
addParameter(parser,'Save_Dec',false,flag);
addParameter(parser,'Save_Meta',true,flag);
addParameter(parser,'Verbose',false,flag);
addParameter(parser,'Save_Name','',@(x) ischar(x) && (isempty(x) || isrow(x)) || isStringScalar(x));
addParameter(parser,'Overwrite',false,flag);
varargin = mto_run_options(varargin);
parse(parser,varargin{:});
opt = parser.Results;
ExperimentSeeds(opt.Global_Seed, opt.Reps);
opt.Reps = double(opt.Reps);
opt.Global_Seed = double(opt.Global_Seed);
opt.Results_Num = double(opt.Results_Num);
if opt.Par_Flag && isempty(ver('parallel'))
    error('MToP:MissingParallel','Parallel Computing Toolbox is required for Parallel (Par_Flag).');
end
opt.Save_Name = char(opt.Save_Name);
if ~isempty(opt.Save_Name)
    [folder,name,ext] = fileparts(opt.Save_Name);
    if isempty(name) || ~strcmpi(ext,'.mat') || isfolder(opt.Save_Name)
        error('MToP:InvalidDataFile','Specify a .mat output file.');
    end
    if ~opt.Overwrite && isfile(opt.Save_Name)
        error('MToP:FileExists','File already exists: %s.',opt.Save_Name);
    end
    % Allow future output directories without creating them during validation.
    while ~isempty(folder) && ~isfolder(folder)
        if isfile(folder)
            error('MToP:OutputFolder','A file blocks the output directory: %s.',folder);
        end
        parent = fileparts(folder);
        if strcmp(parent,folder), break; end
        folder = parent;
    end
end
[algorithms,al] = mto_resolve(algo,'Algorithms');
[problems,pl] = mto_resolve(prob,'Problems');
warnings = {};
budget = 0;
bytes = 0;
for j = 1:numel(problems)
    p = problems{j};
    if isa(p,'Problem')
        for native = BenchmarkMexInfo(p)
            if ~isempty(native.Error), error('MToP:BenchmarkMex','%s',native.Error); end
        end
    end
    validateattributes(p.N,{'numeric'},{'positive','integer','finite','scalar'});
    validateattributes(p.maxFE,{'numeric'},{'positive','integer','finite','scalar'});
    if any(p.M == 1) && any(p.M > 1)
        error('MToP:MixedObjectives','Use separate problems for single- and multi-objective tasks.');
    end
    if ismethod(p,'validateRun'), p.validateRun(); end
    objective = 'Single-objective';
    if max(p.M) > 1, objective = 'Multi-objective'; end
    for k = 1:numel(algorithms)
        a = algorithms{k};
        if ~isempty(al{k})
            labels = strsplit(strjoin(al{k},'/'),'/');
            if ~ismember(objective,labels) || (p.T == 1 && ~ismember('Single-task',labels)) || ...
                    xor(ismember('Stream',labels),isprop(p,'TaskBudget') || any(strcmp(pl{j},'Stream')))
                error('MToP:IncompatiblePair','%s and %s have incompatible task or objective types.',a.Name,p.Name);
            end
        end
        % An extension can validate the pair without a central registration.
        if ismethod(a,'validateRun'), a.validateRun(p); end
        if isempty(al{k})
            warnings{end+1} = sprintf('No catalog labels for %s. Check compatibility.',class(a));
            continue;
        end
        constrained = any(strcmp(pl{j},'Constrained')) || ...
            isa(p,'FunctionProblem') && p.Constrained;
        if constrained && ~ismember('Constrained',labels)
            warnings{end+1} = sprintf('%s does not advertise constraint handling for %s.',a.Name,p.Name);
        end
    end
    budget = budget + p.maxFE;
    % Dense double payload only. Real populations and MAT compression vary.
    if max(p.M) == 1
        bytes = bytes + 8*p.T*(2 + opt.Save_Dec*max(p.D));
    else
        bytes = bytes + 8*p.N*(sum(p.M) + p.T*(1 + opt.Save_Dec*max(p.D)));
    end
end
plan.Version = mto_version();
plan.Options = opt;
plan.Algorithms = cellfun(@(a) a.Name,algorithms,'UniformOutput',false);
plan.Problems = cellfun(@(p) p.Name,problems,'UniformOutput',false);
plan.Runs = numel(algorithms)*numel(problems)*opt.Reps;
plan.BudgetFE = budget*numel(algorithms)*opt.Reps;
plan.EstimatedResultBytes = bytes*numel(algorithms)*opt.Reps*opt.Results_Num;
plan.Warnings = unique(warnings,'stable');
end
