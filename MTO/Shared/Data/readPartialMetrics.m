function [blocks, names] = readPartialMetrics(data)
%READPARTIALMETRICS Read complete rectangular observations in a partial comparison.
% Index holds problem, algorithm and repetition indices in the current file.
blocks = {};
names = {};
if ~isfield(data,'Meta') || ~isstruct(data.Meta) || ~isscalar(data.Meta) || ...
        ~isfield(data.Meta,'PartialMetrics') || ~iscell(data.Meta.PartialMetrics)
    return;
end
blocks = reshape(data.Meta.PartialMetrics,1,[]);
names = cell(size(blocks));
for k = 1:numel(blocks)
    b = blocks{k};
    if ~isstruct(b) || ~isscalar(b) || ~all(isfield(b,{'Entry','Index','Stamp'})) || ...
            ~isstruct(b.Entry) || ~isscalar(b.Entry) || ~all(isfield(b.Entry,{'Name','Result'})) || ...
            ~(ischar(b.Entry.Name) || isStringScalar(b.Entry.Name)) || ~isvarname(b.Entry.Name) || ~isRecordedMeasurement(b.Entry) || ...
            ~iscell(b.Index) || numel(b.Index) ~= 3
        continue;
    end
    valid = true;
    for axis = 1:3
        ids = b.Index{axis};
        if ~isnumeric(ids) || ~isreal(ids) || ~isrow(ids) || isempty(ids) || ...
                ~all(ids == fix(ids) & ids >= 1 & ids <= size(data.Results,axis)) || any(diff(ids) <= 0)
            valid = false;
            break;
        end
    end
    if ~valid, continue; end
    names{k} = char(b.Entry.Name);
end
keep = ~cellfun(@isempty,names);
blocks = blocks(keep);
names = names(keep);
end
