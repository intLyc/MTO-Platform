function [sources, map, axes, changed] = mto_sources(data)
% Project source records without executing callbacks or constructing objects.
meta = struct();
if isfield(data,'Meta') && isstruct(data.Meta) && isscalar(data.Meta), meta = data.Meta; end
changed = wasTransformed(meta);
axes = {};
if all(isfield(meta,{'Sources','SourceIndex','SourceAxes'})) && iscell(meta.Sources) && ...
        isnumeric(meta.SourceIndex) && isequal(size(meta.SourceIndex),size(data.Results)) && ...
        iscell(meta.SourceAxes) && numel(meta.SourceAxes) == 3 && ...
        all(meta.SourceIndex(:) >= 1 & meta.SourceIndex(:) <= numel(meta.Sources) & ...
        meta.SourceIndex(:) == fix(meta.SourceIndex(:)))
    sources = meta.Sources;
    map = meta.SourceIndex;
    axes = meta.SourceAxes;
else
    sources = {struct('Meta',meta,'Shape',[numel(data.Problems),numel(data.Algorithms),data.Reps])};
    map = ones(size(data.Results));
end
end

function yes = wasTransformed(meta)
yes = false;
if ~isfield(meta,'Processing') || isempty(meta.Processing), return; end
events = meta.Processing;
if ~iscell(events), yes = true; return; end
for i = 1:numel(events)
    event = events{i};
    % New scoped transformations are also recorded on the affected leaves.
    % Older unscoped records still apply to the entire dataset.
    if isstruct(event) && isscalar(event) && isfield(event,'AffectedSources') && ...
            isfield(event,'Operation') && any(strcmpi(event.Operation,{'precision','reduce'}))
        continue;
    end
    if ~isstruct(event) || ~isscalar(event) || ~isfield(event,'Operation') || ...
            ~any(strcmpi(event.Operation,{'merge','split'}))
        yes = true;
        return;
    end
end
end
