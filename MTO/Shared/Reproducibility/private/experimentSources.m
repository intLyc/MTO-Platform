function [sources, map, axes, changed] = experimentSources(data)
% Project source records without executing callbacks or constructing objects.
meta = struct();
if isfield(data,'Meta') && isstruct(data.Meta) && isscalar(data.Meta), meta = data.Meta; end
changed = wasTransformed(meta);
axes = {};
if ReadMTODataSourceMap(meta,data,false)
    sources = meta.Sources;
    map = meta.SourceIndex;
    axes = meta.SourceAxes;
else
    % Values can still be inspected. Do not replay a corrupt mapping as
    % if the current order were the order of the original experiment.
    changed = changed || all(isfield(meta,{'Sources','SourceIndex','SourceAxes'}));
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
