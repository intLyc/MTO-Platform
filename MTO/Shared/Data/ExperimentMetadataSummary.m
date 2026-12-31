function lines = ExperimentMetadataSummary(data)
%EXPERIMENTMETADATASUMMARY Describe saved runs without inspecting installed code.
meta = field(data,'Meta',struct());
lines = {sprintf('Problems %d   |   Algorithms %d   |   Runs %d', ...
    numel(data.Problems),numel(data.Algorithms),numel(data.Results))};
history = field(meta,'History',[]);
fe = nan(size(data.Results));
if isstruct(history) && isfield(history,'StopFE') && isequal(size(history),size(fe))
    valid = arrayfun(@(h) isnumeric(h.StopFE) && isscalar(h.StopFE) && isfinite(h.StopFE),history);
    if any(valid(:)), fe(valid) = [history(valid).StopFE]; end
end

% A split can reorder repetitions or leave only part of a merged source.
[mapped,axes] = ReadMTODataSourceMap(meta,data);
if mapped
    ids = unique(meta.SourceIndex(:),'stable');
    for k = 1:numel(ids)
        mask = meta.SourceIndex == ids(k);
        source = meta.Sources{ids(k)};
        reps = unique(axes{3}(mask),'stable');
        lines{end+1} = sprintf('Source %d   |   Runs %d',ids(k),nnz(mask));
        lines = [lines, describe(field(source,'Meta',struct()),reps,fe(mask))];
    end
else
    lines = [lines, describe(meta,1:data.Reps,fe)];
end
events = field(meta,'Processing',{});
if iscell(events) && ~isempty(events)
    names = cellfun(@(e) textValue(e,'Operation'),events,'UniformOutput',false);
    lines{end+1} = ['Processing   ' strjoin(names,' > ')];
end
end

function lines = describe(meta,reps,fe)
hasSettings = isstruct(meta) && isscalar(meta) && any(isfield(meta, ...
    {'PlatformVersion','MATLABVersion','CreatedAt','RunMode','Experiment','Random','Seeds'}));
if ~hasSettings && all(isnan(fe(:)))
    lines = {'No experiment metadata recorded.'};
    return;
end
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
random = field(meta,'Random',struct());
seeds = field(random,'Seeds',field(meta,'Seeds',[]));
seedText = 'Unknown';
if isnumeric(seeds) && isvector(seeds) && ~isempty(reps) && ...
        all(reps >= 1 & reps <= numel(seeds) & reps == fix(reps))
    seeds = seeds(reps);
    if all(isfinite(seeds)) && all(seeds >= 0 & seeds == fix(seeds))
        if numel(seeds) > 2 && all(diff(double(seeds)) == 1)
            seedText = sprintf('%d to %d',seeds(1),seeds(end));
        else
            seedText = strjoin(compose('%d',seeds),', ');
        end
    end
end
lines{end+1} = ['Seeds   ' seedText];
known = fe(~isnan(fe));
actual = 'Unknown';
if ~isempty(known)
    actual = sprintf('%d',min(known));
    if max(known) ~= min(known), actual = sprintf('%d to %d',min(known),max(known)); end
    if numel(known) < numel(fe)
        actual = sprintf('%s (%d of %d runs recorded)',actual,numel(known),numel(fe));
    end
end
lines{end+1} = ['Actual FE per run   ' actual];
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
