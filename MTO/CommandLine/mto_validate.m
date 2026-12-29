function plan = mto_validate(config)
%MTO_VALIDATE Resolve a run configuration without starting the optimizer.
%   plan = mto_validate(struct('Algorithms','DE','Problems','CMT1'));
%   Add Metrics to check analysis compatibility without calculating scores.
%   Constructors and parameter setters may load problem-specific dependencies.
session = mto_session(); %#ok<NASGU>
mto_check_fields(config,{'Action','OutputDir','Algorithms','Problems','Reps','Par_Flag','Save_Meta', ...
    'Results_Num','Save_Dec','Save_Name','Global_Seed','Verbose','Overwrite','Metrics'},'run');
if ~all(isfield(config,{'Algorithms','Problems'}))
    error('MToP:Configuration','Specify Algorithms and Problems.');
end
if isfield(config,'Action') && ~any(strcmpi(config.Action,{'run','validate'}))
    error('MToP:Configuration','Expected a run or validate request.');
end
if isfield(config,'OutputDir')
    mustBeTextScalar(config.OutputDir);
    if isfield(config,'Save_Name') || strlength(config.OutputDir)==0 || isfolder(config.OutputDir) || isfile(config.OutputDir)
        error('MToP:OutputFolder','Use a new OutputDir or specify Save_Name separately.');
    end
    config.Save_Name = fullfile(config.OutputDir,'MTOData.mat');
    config = rmfield(config,'OutputDir');
end
opt = rmfield(config,intersect(fieldnames(config),{'Action','Algorithms','Problems','Metrics'}));
args = namedargs2cell(opt);
[plan,~,problems] = mto_plan(config.Algorithms,config.Problems,args{:});
if isfield(config,'Metrics')
    plan.Metrics = checkMetrics(config.Metrics,problems);
end
end

function names = checkMetrics(names,problems)
if ischar(names) || isstring(names), names = cellstr(names); end
if isempty(names) || ~iscellstr(names) || ~isvector(names)
    error('MToP:InvalidMetric','Specify a metric name or a list of names.');
end
catalog = mto_list('Metrics');
for k = 1:numel(names)
    if strcmpi(names{k},'Reps'), names{k} = 'Reps'; continue; end
    [name,entry] = mto_metric_name(catalog,names{k},struct());
    names{k} = name;
    labels = strsplit(strjoin(entry.Labels,'/'),'/');
    for j = 1:numel(problems)
        p = problems{j};
        objective = 'Single-objective';
        if max(p.M)>1, objective = 'Multi-objective'; end
        if ~ismember(objective,labels) || (p.T==1 && ~ismember('Single-task',labels))
            error('MToP:IncompatibleMetric','Metric %s does not support %s.',name,p.Name);
        end
        if isa(p,'FunctionProblem') && (startsWith(name,'IGD') || strcmp(name,'HV_RefPoint')) && ...
                any(cellfun(@isempty,p.getOptimum()))
            error('MToP:MissingReference','Supply Optimum for %s before requesting %s.',p.Name,name);
        end
    end
end
end
