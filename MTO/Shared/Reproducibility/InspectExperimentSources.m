function statuses = InspectExperimentSources(data, lengths, seeds)
%INSPECTEXPERIMENTSOURCES Describe replayable blocks without executing callbacks.
% Cache file digests only during this inspection, never across user calls.
[sources,map,axes,changed] = experimentSources(data);
ids = unique(map(:)).';
cache = [];
for k = 1:numel(ids)
    id = ids(k);
    subset = map == id;
    source = sources{id};
    % Expose the actual indices accepted by replay, even when names repeat.
    [p,a,r] = ind2sub(size(data.Results,1:3),find(subset));
    idx = {unique(p(:)).',unique(a(:)).',unique(r(:)).'};
    local = {};
    if prod(cellfun(@numel,idx)) == nnz(subset)
        local = SourceRecordIndices(map,axes,idx,source.Shape);
    end
    [status,cache] = replayStatus(source,changed,lengths(subset),local,cache);
    if isempty(local)
        status.Selection = [];
        status.Ready = false;
        status.Reasons{end+1} = 'Select a smaller rectangular block from this source.';
    else
        status.Selection = struct('Problems',idx{1},'Algorithms',idx{2},'Reps',idx{3});
        % Older runners may record seeds without the settings needed for replay.
        % Report a single sequence only when all runs agree per repetition.
        if isempty(status.Seeds)
            recorded = reshape(seeds(idx{:}),[],numel(idx{3}));
            if all(isfinite(recorded),'all') && all(recorded == recorded(1,:),'all')
                status.Seeds = recorded(1,:);
            end
        end
    end
    status.Index = id;
    status.Records = nnz(subset);
    status.PlatformVersion = '';
    if isstruct(source) && isfield(source,'Meta') && isstruct(source.Meta) && ...
            isscalar(source.Meta) && isfield(source.Meta,'PlatformVersion')
        status.PlatformVersion = source.Meta.PlatformVersion;
    end
    statuses(k) = status; %#ok<AGROW>
end
end
