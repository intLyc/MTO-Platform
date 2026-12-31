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
info.Sources = InspectExperimentSources(data,layout.HistoryLengths,seeds);
info.ReplayReady = isscalar(info.Sources) && info.Sources.Ready;
end
