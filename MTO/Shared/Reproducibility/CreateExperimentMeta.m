function meta = CreateExperimentMeta(data, problems, algorithms, mode, seeds, parallel, count, saveDec)
%CREATEEXPERIMENTMETA Capture experiment settings before the first run.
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
% A single index serves the whole experiment, including repeated presets.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
index = experimentSourceIndex(root);
% Common execution paths are recorded once. Other operators are recorded
% with the selected algorithms and problems that reference them.
[shared,index] = experimentHelpers(index,{'Algorithm','Problem','parRun'});
[meta.Environment.SharedSHA256, cache] = experimentSourceDigests(shared, []);
meta.Random.Generator = '';
meta.Random.Seeds = seeds;
if ~isempty(seeds), meta.Random.Generator = 'threefry'; end
meta.Experiment.Parallel = logical(parallel);
meta.Experiment.ResultsNum = count;
meta.Experiment.SaveDec = logical(saveDec);
[meta.Experiment.Problems, index, cache] = describe(problems, data.Problems, root, index, cache);
[meta.Experiment.Algorithms, index] = describe(algorithms, data.Algorithms, root, index, cache);
if ~isempty(fieldnames(index.PrivateSHA256))
    meta.Environment.PrivateSHA256 = index.PrivateSHA256;
end
meta.Processing = {};
end

function [entries, index, cache] = describe(objects, descriptors, root, index, cache)
classes = cellfun(@class, objects(:).', 'UniformOutput', false);
entries = struct('Class', classes, 'Name', {descriptors.Name});
for i = 1:numel(objects)
    object = objects{i};
    file = which(classes{i});
    installed = startsWith(file, {[fullfile(root,'Problems') filesep], [fullfile(root,'Algorithms') filesep]});
    entries(i).SHA256 = MToPFileDigest(file);
    entries(i).Parameters = [];
    entries(i).Application = [];
    if isa(object,'FunctionProblem')
        entries(i).Application = object.describe();
    elseif isfield(descriptors,'Para')
        entries(i).Parameters = ExperimentParameters(object,descriptors(i).Para);
    elseif installed && isa(object,'Problem')
        % Do not invoke additional methods on unknown user-supplied classes.
        entries(i).Parameters = ExperimentParameters(object);
        if isprop(object,'TaskParameters')
            entries(i).TaskParameters = object.TaskParameters;
        end
    end
    if ~isa(object,'Problem') && ~isa(object,'Algorithm'), continue; end
    helpers = inheritedSources(metaclass(object));
    owner = '';
    if installed
        owner = file;
        [helpers,index] = experimentHelpers(index,helpers,object,file);
    end
    if isa(object,'Problem')
        helpers = [helpers, reshape(object.RequiredMex,1,[])];
    end
    [digests,cache] = experimentSourceDigests(helpers,cache,owner);
    if ~isempty(fieldnames(digests)), entries(i).Helpers = digests; end
end
end

function names = inheritedSources(type)
names = {};
for k = 1:numel(type.SuperclassList)
    parent = type.SuperclassList(k);
    if ismember(parent.Name,{'Algorithm','Problem','handle'}), continue; end
    names = [names, {parent.Name}, inheritedSources(parent)]; %#ok<AGROW>
end
end
