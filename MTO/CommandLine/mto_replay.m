function [result, rerun] = mto_replay(input, options)
%MTO_REPLAY Re-run a rectangular selection from one source, then compare.
%   result = mto_replay('D.mat','Problems',1,'Algorithms','MFEA','Reps',[1 3]);
%   [result,D] = mto_replay(D,'Applications',struct('Plant',@plantFactory));
%   Never executes saved problem handles or overwrites a file. Replays use
%   the current implementation. Check EnvironmentDifferences and Matched.
%   ReferenceMatched checks archived fronts and HV points on the returned
%   data. ReferenceRestored indicates a difference from the live defaults.
arguments
    input
    options.Problems = []
    options.Algorithms = []
    options.Reps = []
    options.Applications (1,1) struct = struct()
    options.Tolerance (1,1) double {mustBeNonnegative,mustBeFinite} = 0
end
session = mto_session(); %#ok<NASGU>
[data,layout] = mto_read_input(input);
[sources,map,axes,changed] = mto_sources(data);
idx = {mto_indices(options.Problems,{data.Problems.Name}),...
    mto_indices(options.Algorithms,{data.Algorithms.Name}),1:data.Reps};
if ~isempty(options.Reps)
    validateattributes(options.Reps,{'numeric'},{'vector','positive','integer','<=',data.Reps});
    idx{3} = mto_indices(options.Reps,cell(1,data.Reps));
end
ids = unique(map(idx{:}));
if numel(ids) ~= 1
    error('MToP:MixedSources','Select a rectangular block from one source. See mto_inspect.');
end
source = sources{ids};
local = mto_source_axes(map,axes,idx);
if isempty(local)
    error('MToP:MixedSources','Source coordinates are not rectangular. Select a smaller block.');
end
status = mto_replay_status(source,changed,layout.HistoryLengths(idx{:}),local);
if ~isempty(status.Reasons)
    error('MToP:ReplayUnavailable','%s',strjoin(status.Reasons,' '));
end
m = source.Meta;
e = m.Experiment;
A = rebuild(e.Algorithms(local{2}),options.Applications);
P = rebuild(e.Problems(local{1}),options.Applications);
seeds = reshape(m.Random.Seeds(local{3}),1,[]);
[~,algorithms,problems] = mto_plan(A,P,'Reps',numel(seeds),'Results_Num',e.ResultsNum,...
    'Par_Flag',e.Parallel,'Save_Dec',e.SaveDec);
checkParameters(algorithms,e.Algorithms(local{2}));
checkParameters(problems,e.Problems(local{1}));
for k = 1:numel(problems)
    expected = data.Problems(idx{1}(k));
    for key = {'N','T','M','D','maxFE','Lb','Ub'}
        if ~isequaln(problems{k}.(key{1}),expected.(key{1}))
            error('MToP:ReplaySettings','Reconstructed %s differs in %s.',expected.Name,key{1});
        end
    end
end
rerun = RunMTOExperiment(algorithms,problems,numel(seeds),e.Parallel, ...
    e.ResultsNum,e.SaveDec,seeds,true,false);
[rerun,result.ReferenceMatched,result.ReferenceRestored] = restoreReferences( ...
    rerun,data.Problems(idx{1}),source,local{1});
ValidateMTOData(rerun);
reference = data.Results(idx{:});
if ~isfield(reference,'Dec') && e.SaveDec && isfield(data.Meta,'PartialDec')
    saved = data.Meta.PartialDec(idx{:});
    if all([saved.Position]>0), [reference.Dec] = saved.Value; end
end
result.EnvironmentDifferences = status.EnvironmentDifferences;
result.SourceIndex = ids;
result.Seeds = seeds;
result.Records = numel(reference);
result.Tolerance = options.Tolerance;
result.ObjectiveError = difference({reference.Obj},{rerun.Results.Obj});
result.ConstraintError = difference({reference.CV},{rerun.Results.CV});
result.DecisionError = [];
errors = [result.ObjectiveError,result.ConstraintError];
if e.SaveDec
    if ~isfield(reference,'Dec'), error('MToP:MissingDecisions','Recorded decisions unavailable.'); end
    result.DecisionError = difference({reference.Dec},{rerun.Results.Dec});
    errors(end+1) = result.DecisionError;
end
result.HistoryMatched = [];
if isfield(data.Meta,'History') && isequal(size(data.Meta.History),size(data.Results))
    old = data.Meta.History(idx{:});
    result.HistoryMatched = true;
    for field = {'CheckpointFE','TaskCheckpointFE','StopFE','CheckpointIndices'}
        key = field{1};
        if isfield(old,key) && ~isequaln({old.(key)},{rerun.Meta.History.(key)})
            result.HistoryMatched = false;
        end
    end
end
result.Matched = all(errors <= options.Tolerance) && ~isequal(result.HistoryMatched,false) ...
    && ~isequal(result.ReferenceMatched,false);
end

function [rerun,matched,restored] = restoreReferences(rerun,archived,source,indices)
% Restore analysis settings after optimization. Keep the newly constructed
% evaluators and never call handles from the source archive.
matched = [];
restored = false;
if ~any([rerun.Problems.M] > 1), return; end
if isfield(source,'Problems'), archived = source.Problems(indices); end
if ~any(isfield(archived,{'Optimum','ReferenceOverride'})), return; end
snapshot.Problems = archived;
snapshot.Meta.Experiment.Problems = source.Meta.Experiment.Problems(indices);
expected = ResolveMTOReference(snapshot);
live = ResolveMTOReference(rerun);
for p = unique([expected.Problem])
    tasks = expected([expected.Problem] == p);
    if isfield(archived,'Optimum')
        values = archived(p).Optimum;
        if isnumeric(values) || (iscell(values) && all(cellfun(@isnumeric,values(:))))
            rerun.Problems(p).Optimum = values;
        end
    end
    base = rerun.Problems(p);
    base.ReferenceOverride = [];
    saved = readTaskReferences(base,snapshot.Meta.Experiment.Problems(p).Class);
    extra = TaskReferenceOverrides(tasks,saved);
    if ~isempty(extra) || isfield(rerun.Problems,'ReferenceOverride')
        rerun.Problems(p).ReferenceOverride = extra;
    end
end
matched = sameReferences(expected,ResolveMTOReference(rerun));
restored = matched && ~sameReferences(expected,live);
end

function same = sameReferences(a,b)
same = isequaln({a.FrontKind},{b.FrontKind}) && isequaln({a.Front},{b.Front}) && ...
    isequaln({a.HVPoint},{b.HVPoint});
end

function checkParameters(objects,entries)
for i = 1:numel(objects)
    if isa(objects{i},'FunctionProblem'), continue; end
    expected = entries(i).Parameters;
    actual = ExperimentParameters(objects{i});
    if ~isequal({expected.Key},{actual.Key}) || ~isequal({expected.Value},{actual.Value})
        error('MToP:ReplaySettings','Reconstructed parameters differ for %s. Check the recorded settings and installed defaults.',entries(i).Name);
    end
end
end

function spec = rebuild(entries,registry)
spec = cell(1,numel(entries));
for i = 1:numel(entries)
    item = entries(i);
    if strcmp(item.Class,'FunctionProblem')
        problem = mto_application(registry,item.Name);
        if ~isequaln(problem.describe(),item.Application)
            error('MToP:ApplicationChanged','Application %s differs from the recorded version.',item.Name);
        end
        spec{i} = problem;
        continue;
    end
    params = mto_replay_parameters(item);
    if strcmp(item.Class,'PKACP') && isfield(item,'TaskParameters') && ~isempty(item.TaskParameters)
        % The task cache is generated independently of the optimization seed.
        problem = PKACP(item.Name,item.TaskParameters);
        problem.setParameter({item.Parameters.Value});
        spec{i} = problem;
    else
        spec{i} = struct('Name',item.Class,'DisplayName',item.Name,'Parameters',params);
    end
end
end

function delta = difference(x,y)
% GUI and command-line Pareto cells use opposite row/column orientations.
if iscell(x) && iscell(y) && numel(x) == numel(y)
    delta = 0;
    for i = 1:numel(x), delta = max(delta,difference(x{i},y{i})); end
elseif isequaln(x,y)
    delta = 0;
elseif isnumeric(x) && isnumeric(y) && isequal(size(x),size(y))
    same = x==y | (isnan(x) & isnan(y));
    diff = abs(double(x(~same))-double(y(~same)));
    delta = max([0;diff(:)]);
    if any(~isfinite(diff)), delta = Inf; end
else
    delta = Inf;
end
end
