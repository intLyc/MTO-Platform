function status = mto_replay_status(source, changed, lengths, selection)
% Check evidence in an archive. This deliberately never calls a stored Fnc.
reasons = {};
differences = {};
applications = {};
defaults = {};
seeds = [];
m = struct();
if isstruct(source) && isscalar(source) && isfield(source,'Meta') && ...
        isstruct(source.Meta) && isscalar(source.Meta), m = source.Meta; end
if ~isfield(m,'SchemaVersion') || ~isequal(m.SchemaVersion,2) || ...
        ~all(isfield(m,{'Environment','Random','Experiment','MATLABVersion','PlatformVersion'}))
    reasons{end+1} = 'No complete v2 experiment settings. Historical values can still be analyzed.';
else
    try
        if ~strcmp(m.PlatformVersion,mto_version()), differences{end+1} = 'MToP release'; end
        if ~strcmp(m.MATLABVersion,version('-release')), differences{end+1} = 'MATLAB release'; end
        if ~strcmp(m.Environment.Platform,computer), differences{end+1} = 'Computer architecture'; end
        if ~isequaln(m.Environment.Statistics,ver('stats')), differences{end+1} = 'Statistics toolbox'; end
        if ~isequaln(m.Environment.Parallel,ver('parallel')), differences{end+1} = 'Parallel toolbox'; end
        for base = {'Algorithm','Problem'}
            if ~strcmp(m.Environment.([base{1} 'SHA256']),MToPFileDigest(which(base{1})))
                differences{end+1} = [base{1} ' source'];
            end
        end
        cache = [];
        if isfield(m.Environment,'SharedSHA256')
            [changes,cache] = checkSources(m.Environment.SharedSHA256,cache);
            differences = [differences,changes];
        end
        if ~strcmp(m.Random.Generator,'threefry') || ~isnumeric(m.Random.Seeds) || ...
                numel(m.Random.Seeds) ~= source.Shape(3) || any(~isfinite(m.Random.Seeds(:))) || ...
                any(m.Random.Seeds(:)<0 | m.Random.Seeds(:)>2^32-1 | m.Random.Seeds(:)~=fix(m.Random.Seeds(:)))
            reasons{end+1} = 'Missing or unsupported repetition seeds.';
        else
            seeds = reshape(m.Random.Seeds,1,[]);
            if nargin > 3, seeds = seeds(selection{3}); end
        end
        e = m.Experiment;
        if ~all(isfield(e,{'Parallel','ResultsNum','SaveDec','Problems','Algorithms'})) || ...
                numel(e.Problems) ~= source.Shape(1) || numel(e.Algorithms) ~= source.Shape(2)
            reasons{end+1} = 'Incomplete experiment descriptors.';
        end
        if changed || any(lengths(:) ~= e.ResultsNum) || ...
                (isfield(m,'Processing') && ~isempty(m.Processing) && ...
                (~iscell(m.Processing) || ~all(cellfun(@(x)isfield(x,'Operation') && ...
                    ismember(lower(x.Operation),{'split','merge'}),m.Processing))))
            reasons{end+1} = 'Processed or shortened history. Compare the original run instead.';
        end
        root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
        for kind = {'Algorithms','Problems'}
            items = e.(kind{1});
            if nargin > 3, items = items(selection{1+strcmp(kind{1},'Algorithms')}); end
            for j = 1:numel(items)
                item = items(j);
                if strcmp(item.Class,'FunctionProblem')
                    applications{end+1} = item.Name;
                elseif ~isstruct(item.Parameters) || ~all(isfield(item.Parameters,{'Name','Key','Value'}))
                    reasons{end+1} = sprintf('Parameters unavailable for %s.',item.Name);
                else
                    try
                        [~,keys] = mto_replay_parameters(item);
                        if ~isempty(keys)
                            defaults = [defaults,strcat(item.Name,'.',keys)]; %#ok<AGROW>
                        end
                    catch err
                        reasons{end+1} = err.message;
                    end
                end
                file = '';
                if isvarname(item.Class), file = which(item.Class); end
                if isempty(file)
                    reasons{end+1} = sprintf('Missing class %s.',item.Class);
                else
                    if ~strcmp(item.Class,'FunctionProblem') && ~startsWith(file,[fullfile(root,kind{1}) filesep])
                        reasons{end+1} = sprintf('%s resolves outside the %s catalog.',item.Class,kind{1});
                    end
                    if isempty(item.SHA256) || ~strcmp(item.SHA256,MToPFileDigest(file))
                        differences{end+1} = [item.Class ' source'];
                    end
                end
                if strcmp(item.Class,'PKACP') && (~isfield(item,'TaskParameters') || isempty(item.TaskParameters))
                    differences{end+1} = 'PKACP task parameters unavailable. Check the original cache.';
                end
                if isfield(item,'Helpers') && isstruct(item.Helpers)
                    [changes,cache] = checkSources(item.Helpers,cache);
                    differences = [differences,changes]; %#ok<AGROW>
                end
            end
        end
    catch
        reasons{end+1} = 'Invalid metadata or unsupported parameter descriptors.';
    end
end
status.Ready = isempty(reasons) && isempty(applications);
status.Reasons = unique(reasons,'stable');
status.RequiredApplications = unique(applications,'stable');
status.DefaultChecks = unique(defaults,'stable');
status.Seeds = seeds;
status.EnvironmentDifferences = unique(differences,'stable');
end

function [differences,cache] = checkSources(saved,cache)
% Compare only fingerprints present in the archive. Reuse the current
% digest across entries, but compare each entry's own recorded value.
differences = {};
names = fieldnames(saved);
[current,cache] = experimentSourceDigests(names,cache);
for k = 1:numel(names)
    name = names{k};
    if ~isfield(current,name) || isempty(saved.(name)) || ~strcmp(saved.(name),current.(name))
        differences{end+1} = [name ' resolution'];
    end
end
end
