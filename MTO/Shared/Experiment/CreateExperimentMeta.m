function meta = CreateExperimentMeta(data, problems, algorithms, mode, seeds, parallel, count, saveDec)
%CREATEEXPERIMENTMETA Capture opt-in provenance before the first run.
state = rng;
cleanup = onCleanup(@() rng(state));
meta.SchemaVersion = 2;
meta.PlatformVersion = mto_version();
meta.MATLABVersion = version('-release');
meta.CreatedAt = char(datetime('now', 'TimeZone', 'UTC', 'Format', "yyyy-MM-dd'T'HH:mm:ss'Z'"));
meta.RunMode = mode;
meta.Environment.Platform = computer;
meta.Environment.MATLAB = version;
meta.Environment.Statistics = ver('stats');
meta.Environment.Parallel = ver('parallel');
meta.Environment.AlgorithmSHA256 = MToPFileDigest(which('Algorithm'));
meta.Environment.ProblemSHA256 = MToPFileDigest(which('Problem'));
% Changes in shared population initialization can change seeded trajectories
% even when the optimizer's own file is unchanged. Record the resolved code.
for name = {'Initialization','Initialization_MF','Initialization_MF_MO',...
        'Initialization_MF_One','Initialization_One','Selection_MF',...
        'GA_Crossover','GA_Mutation','DE_Crossover','DE_Crossover_Exp',...
        'RecordAlgorithmResult','FinalizeAlgorithmResult','BufferedResultIndices','SampleResultByFE'}
    meta.Environment.SharedSHA256.(name{1}) = MToPFileDigest(which(name{1}));
end
meta.Random.Generator = '';
meta.Random.Seeds = seeds;
if ~isempty(seeds), meta.Random.Generator = 'threefry'; end
meta.Experiment.Parallel = logical(parallel);
meta.Experiment.ResultsNum = count;
meta.Experiment.SaveDec = logical(saveDec);
meta.Experiment.Problems = describe(problems, data.Problems);
meta.Experiment.Algorithms = describe(algorithms, data.Algorithms);
meta.Processing = {};
end

function entries = describe(objects, descriptors)
classes = cellfun(@class, objects(:).', 'UniformOutput', false);
entries = struct('Class', classes, 'Name', {descriptors.Name});
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
for i = 1:numel(objects)
    object = objects{i};
    file = which(classes{i});
    entries(i).SHA256 = MToPFileDigest(file);
    entries(i).Parameters = [];
    entries(i).Application = [];
    if isa(object,'FunctionProblem')
        entries(i).Application = object.describe();
    elseif isfield(descriptors,'Para')
        entries(i).Parameters = ExperimentParameters(object,descriptors(i).Para);
    elseif startsWith(file,[fullfile(root,'Problems') filesep])
        % Do not invoke additional methods on unknown user-supplied classes.
        entries(i).Parameters = ExperimentParameters(object);
        if strcmp(classes{i},'PKACP')
            entries(i).TaskParameters = object.TaskParameters;
        end
    end
    helpers = {};
    if ismember(classes{i},{'CEDE_DRL','SSLT_DE','SSLT_GA'})
        prefix = 'SSLT';
        if strcmp(classes{i},'CEDE_DRL'), prefix = 'CEDE_DRL'; end
        helpers = {[prefix '_TrainModel'],[prefix '_UpdateModel'],'trainNet','testNet',...
            'Estimate','dropout','iniA','MgaussRandom'};
    elseif strcmp(classes{i},'CMO_LKT')
        helpers = {'Generation1_tasks_all_best','Generation2_tasks_all_best',...
            'mutation1_tasks_all_best','mutation2_tasks_all_best'};
    elseif isa(object,'Problem')
        native = BenchmarkMexInfo(classes{i});
        if ~isempty(native), helpers = {native.Name}; end
    end
    for key = helpers
        entries(i).Helpers.(key{1}) = MToPFileDigest(which(key{1}));
    end
end
end
