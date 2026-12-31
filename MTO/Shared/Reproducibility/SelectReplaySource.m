function [source, local, status] = SelectReplaySource(data, lengths, idx)
%SELECTREPLAYSOURCE Resolve an exact rectangular selection for a replay.
[sources,map,axes,changed] = experimentSources(data);
ids = unique(map(idx{:}));
if numel(ids) ~= 1
    error('MToP:MixedSources','Select a rectangular block from one source. See mto_inspect.');
end
source = sources{ids};
local = SourceRecordIndices(map,axes,idx,source.Shape);
if isempty(local)
    error('MToP:MixedSources','Source coordinates are invalid or not rectangular. Select a smaller block.');
end
status = replayStatus(source,changed,lengths(idx{:}),local,[]);
status.Index = ids;
end
