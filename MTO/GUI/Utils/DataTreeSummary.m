function [lines, info] = DataTreeSummary(data)
% Compact display rows for a validated archive. Inspect sizes only.
lengths = arrayfun(@(r) size(r.CV,2), data.Results);
lo = min(lengths(:));
hi = max(lengths(:));
info.Limits = [lo hi];
range = num2str(lo);
if lo ~= hi, range = sprintf('%d-%d',lo,hi); end
info.Suffix = sprintf('    [P %d   A %d   Reps %d   CP %s]', ...
    numel(data.Problems),numel(data.Algorithms),data.Reps,range);

saved = 0;
if isfield(data.Results,'Dec')
    saved = nnz(~cellfun(@isempty,{data.Results.Dec}));
elseif isfield(data,'Meta') && isstruct(data.Meta) && isscalar(data.Meta) && ...
        isfield(data.Meta,'PartialDec') && isstruct(data.Meta.PartialDec) && ...
        isequal(size(data.Meta.PartialDec),size(data.Results)) && isfield(data.Meta.PartialDec,'Value')
    saved = nnz(~cellfun(@isempty,{data.Meta.PartialDec.Value}));
end
dec = 'none';
if saved == numel(data.Results)
    dec = 'all';
elseif saved > 0
    dec = sprintf('partial (%d/%d)',saved,numel(data.Results));
end
lines = {};
for field = {'Algorithms','Problems'}
    items = data.(field{1});
    names = cell(1,numel(items));
    for i = 1:numel(items)
        name = '';
        if isfield(items,'Name'), name = items(i).Name; end
        if isStringScalar(name) && ~ismissing(name), name = char(name); end
        if ~ischar(name) || ~isrow(name) || isempty(strtrim(name))
            name = sprintf('%s %d',field{1}(1:end-1),i);
        end
        names{i} = name;
    end
    lines = [lines, wrap(sprintf('%s (%d)',field{1},numel(items)),names)];
end
[~,partial] = readPartialMetrics(data);
metrics = CachedMetricNames(data);
if isempty(metrics)
    lines{end+1} = ['Dec ' dec];
else
    lines = [lines, wrap(['Dec ' dec '   |   Metrics'],metrics)];
end
lines = [lines, wrap('Partial metrics',unique(partial,'stable'))];
end

function rows = wrap(label,names)
% Keep repeated names, original order and individual long labels intact.
rows = {};
for k = 1:numel(names)
    if isempty(rows)
        rows{1} = [label '  ' names{k}];
    elseif numel(rows{end}) + 2 + numel(names{k}) > 78
        rows{end+1} = ['    ' names{k}];
    else
        rows{end} = [rows{end} ', ' names{k}];
    end
end
end
