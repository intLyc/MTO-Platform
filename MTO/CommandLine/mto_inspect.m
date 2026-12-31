function info = mto_inspect(input)
%MTO_INSPECT Summarize a trusted MTOData file or structure without running it.
%   ReplayReady concerns recorded inputs. Only mto_replay compares numbers.
session = mto_session(); %#ok<NASGU>
[data,layout] = mto_read_input(input);
info.Shape = [numel(data.Problems),numel(data.Algorithms),data.Reps];
info.Problems = {data.Problems.Name};
info.Algorithms = {data.Algorithms.Name};
info.Records = numel(data.Results);
info.CheckpointRange = [min(layout.HistoryLengths(:)),max(layout.HistoryLengths(:))];
info.Decisions = nnz(layout.DecisionLengths);
info.PartialDecisions = 0;
info.UnalignedDecisions = nnz(layout.UnalignedDec);
if ~isfield(data.Results,'Dec') && isfield(data,'Meta') && isstruct(data.Meta) && ...
        isscalar(data.Meta) && isfield(data.Meta,'PartialDec') && isstruct(data.Meta.PartialDec) && ...
        isequal(size(data.Meta.PartialDec),size(data.Results)) && ...
        all(isfield(data.Meta.PartialDec,{'Position','Value','Unaligned'}))
    partial = data.Meta.PartialDec;
    available = arrayfun(@(r) ~isempty(r.Value),partial);
    info.PartialDecisions = nnz(available);
    info.Decisions = info.PartialDecisions;
    info.UnalignedDecisions = nnz(available & reshape([partial.Unaligned],size(partial)));
end
info.FinalObjectiveOnly = nnz(layout.FinalObjectiveOnly);
if isfield(data.Problems,'M') && any([data.Problems.M]>1)
    info.Reference = ReferenceSummary(ResolveMTOReference(data),data);
end
[~,partialNames] = readPartialMetrics(data);
if ~isempty(partialNames), info.PartialMetrics = unique(partialNames,'stable'); end
[~,stopFE,seeds,sampled] = ReadRunMetadata(data);
info.RecordedFE = nnz(isfinite(stopFE));
info.RecordedCheckpointFE = nnz(sampled);
info.RecordedSeeds = nnz(isfinite(seeds));
info.Metrics = struct('Name',{},'Provenance',{});
if isfield(data,'Metrics') && isstruct(data.Metrics) && isfield(data.Metrics,'Name')
    for k = 1:numel(data.Metrics)
        name = data.Metrics(k).Name;
        info.Metrics(k).Name = name;
        info.Metrics(k).Provenance = MetricProvenance(data,name);
    end
end
[sources,map,axes,changed] = mto_sources(data);
ids = unique(map(:)).';
info.ReplayReady = isscalar(ids);
for k = 1:numel(ids)
    id = ids(k);
    subset = map == id;
    source = sources{id};
    % Expose the actual indices accepted by replay, even when names repeat.
    [p,a,r] = ind2sub(info.Shape,find(subset));
    idx = {unique(p(:)).',unique(a(:)).',unique(r(:)).'};
    local = {};
    if prod(cellfun(@numel,idx)) == nnz(subset)
        local = mto_source_axes(map,axes,idx);
    end
    if isempty(local)
        status = mto_replay_status(source,changed,layout.HistoryLengths(subset));
        status.Selection = [];
        status.Ready = false;
        status.Reasons{end+1} = 'Select a smaller rectangular block from this source.';
    else
        status = mto_replay_status(source,changed,layout.HistoryLengths(subset),local);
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
    info.Sources(k) = status;
    info.ReplayReady = info.ReplayReady && status.Ready;
end
end
