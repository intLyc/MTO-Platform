function lines = ExperimentMetadataSummary(data)
%EXPERIMENTMETADATASUMMARY Inspect saved runs only when the user asks.
meta = field(data,'Meta',struct());
lines = {sprintf('Problems %d   |   Algorithms %d   |   Runs %d', ...
    numel(data.Problems),numel(data.Algorithms),numel(data.Results))};
[~,fe,seeds,sampled] = ReadRunMetadata(data);
% Use the same replay checks as the CLI. Incomplete legacy descriptors
% must not prevent the viewer from showing the values that are present.
sources = [];
try
    layout = ValidateMTOData(data);
    sources = InspectExperimentSources(data,layout.HistoryLengths,seeds);
catch
    % Some old files have no names or usable reference descriptors.
end

if ReadMTODataSourceMap(meta,data)
    ids = unique(meta.SourceIndex(:),'stable');
    blocks = cell(1,numel(ids));
    for k = 1:numel(ids)
        id = ids(k);
        mask = meta.SourceIndex == id;
        [p,a,r] = ind2sub(size(data.Results,1:3),find(mask));
        label = sprintf('Source %d   |   P %s   A %s   Reps %s   |   Runs %d', ...
            id,indices(p),indices(a),indices(r),nnz(mask));
        original = field(meta.Sources{id},'Meta',struct());
        blocks{k} = [{label}, describe(original,fe(mask),seeds(mask),sampled(mask)), ...
            processing(original), replay(sources,id)];
    end
    lines = [lines, blocks{:}];
else
    lines = [lines, describe(meta,fe(:),seeds(:),sampled(:)), replay(sources,1)];
end
lines = [lines, processing(meta)];
end

function lines = describe(meta,fe,seeds,sampled)
hasSettings = isstruct(meta) && isscalar(meta) && any(isfield(meta, ...
    {'PlatformVersion','MATLABVersion','CreatedAt','RunMode','Experiment','Random','Seeds'}));
lines = {};
if hasSettings
    release = textValue(meta,'MATLABVersion');
    if isstrprop(release(1),'digit'), release = ['R' release]; end
    lines = {sprintf('MToP %s   |   MATLAB %s   |   %s',textValue(meta,'PlatformVersion'), ...
        release,textValue(meta,'RunMode')), ['Created   ' textValue(meta,'CreatedAt')]};
    settings = field(meta,'Experiment',struct());
    parallel = field(settings,'Parallel',[]);
    saveDec = field(settings,'SaveDec',[]);
    if islogical(parallel) && isscalar(parallel) && islogical(saveDec) && isscalar(saveDec)
        flags = {'off','on'};
        lines{end+1} = sprintf('Parallel %s   |   Save Dec %s',flags{1+parallel},flags{1+saveDec});
    end
elseif all(isnan(fe)) && all(isnan(seeds)) && ~any(sampled)
    lines = {'No experiment metadata recorded.'};
    return;
end
known = unique(seeds(isfinite(seeds)),'stable');
seedText = 'Unknown';
if ~isempty(known)
    if numel(known) > 2 && all(diff(known) == 1)
        seedText = sprintf('%d to %d',known(1),known(end));
    else
        seedText = strjoin(compose('%d',known),', ');
    end
    if any(isnan(seeds)), seedText = [seedText ' (partial)']; end
end
lines{end+1} = ['Seeds   ' seedText];
known = fe(isfinite(fe));
actual = 'Unknown';
if ~isempty(known)
    actual = sprintf('%d',min(known));
    if max(known) ~= min(known), actual = sprintf('%d to %d',min(known),max(known)); end
    if numel(known) < numel(fe)
        actual = sprintf('%s (%d of %d runs recorded)',actual,numel(known),numel(fe));
    end
end
lines{end+1} = ['Actual FE per run   ' actual];
if any(sampled & isnan(fe))
    lines{end+1} = sprintf('Checkpoint FE   %d of %d runs recorded',nnz(sampled),numel(fe));
end
end

function line = replay(sources,id)
line = {'Replay   Not checked'};
if isempty(sources), return; end
s = sources([sources.Index]==id);
if ~isscalar(s), return; end
if ~isempty(s.Reasons)
    line = {['Replay   ' s.Reasons{1}]};
elseif ~isempty(s.RequiredApplications)
    line = {['Replay   Requires application: ' strjoin(s.RequiredApplications,', ')]};
elseif ~isempty(s.Warnings)
    line = {'Replay   Ready with environment differences'};
elseif s.Ready
    line = {'Replay   Ready'};
end
end

function lines = processing(meta)
lines = {};
events = field(meta,'Processing',{});
if ~iscell(events), return; end
names = cell(1,numel(events));
for i = 1:numel(events)
    event = events{i};
    % Source-specific transformations are displayed next to their source.
    if isfield(event,'AffectedSources'), continue; end
    name = textValue(event,'Operation');
    arg = field(event,'Argument',[]);
    if any(strcmpi(name,{'reduce','precision'})) && isnumeric(arg) && isscalar(arg)
        name = sprintf('%s %d',name,arg);
    end
    names{i} = name;
end
names = names(~cellfun(@isempty,names));
if ~isempty(names), lines = {['Processing   ' strjoin(names,' > ')]}; end
end

function s = indices(v)
v = unique(v);
if numel(v)>1 && all(diff(v)==1)
    s = sprintf('%d-%d',v(1),v(end));
else
    s = strjoin(compose('%d',v),', ');
end
end

function value = field(s,key,fallback)
value = fallback;
if isstruct(s) && isscalar(s) && isfield(s,key), value = s.(key); end
end

function value = textValue(s,key)
value = field(s,key,'');
if isStringScalar(value) && ~ismissing(value), value = char(value); end
if ~ischar(value) || ~isrow(value) || isempty(value), value = 'Unknown'; end
end
