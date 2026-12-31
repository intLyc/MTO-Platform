function [output, info] = mto_process(operation, input, argument, options)
%MTO_PROCESS Apply the Data Process module's transformations in memory.
%   parts = mto_process('Split', D, 'Algorithms');
%   [D2, info] = mto_process('Merge', parts, 'Algorithms');
%   D2 = mto_process('Merge', parts, 'Algorithms', 'PreserveHistory', true);
%   D3 = mto_process('Reduce', D, 30);
%   D4 = mto_process('Precision', D, -4);
%
%   Split and Merge accept Problems (1), Algorithms (2), or Reps (3).
%   Merge aligns matching configurations and uses the shortest history in
%   each block. If the inputs only overlap in part, output is a cell array
%   of complete datasets. info.Groups lists the source indices of each.
%   PreserveHistory=true keeps each run's original checkpoint count.
%   All operations accept previous groups directly. Nested input cells are
%   read in order. Split returns a flat list of parts across all groups.
%   Reduce samples up to the requested number of checkpoints. Precision
%   rounds Obj and CV to multiples of 10^argument, leaving Dec intact.
%   The optional second output reports any discarded data or metric caches.
%   PartialMetrics lists absolute metrics measured on only part of a group.
%   Split restores them when a selected dataset has full coverage.
%   After Precision, DroppedMetrics also lists metrics that lost only some
%   recorded scores. The remaining blocks are still available on Split.
%   PartialDec indicates a mixture of recorded and unavailable decisions.
%   UnalignedDec flags legacy decision histories with independent lengths.
%   DroppedDec means the merged Results omits Dec. Meta.PartialDec retains
%   those values for subsequent splits that isolate recorded experiments.

arguments
    operation
    input
    argument
    options.PreserveHistory (1,1) logical = false
end
session = mto_session('path'); %#ok<NASGU>
operation = lower(char(operation));
if options.PreserveHistory && ~strcmp(operation,'merge')
    error('MToP:DataOperation','PreserveHistory applies only to Merge.');
end
if ismember(operation, {'split', 'merge'}) && ~isnumeric(argument)
    dimensions = {'Problems', 'Algorithms', 'Reps'};
    argument = find(strcmpi(argument, dimensions), 1);
    if isempty(argument)
        error('MToP:DataDimension', 'Use Problems, Algorithms, or Reps.');
    end
end
if iscell(input)
    input = datasets(input);
    if isempty(input), error('MToP:MergeSelection','Provide at least one dataset.'); end
    if ~strcmp(operation,'merge')
        output = cell(1,numel(input));
        for i = 1:numel(input)
            if nargout > 1
                [output{i},details(i)] = mto_process(operation,input{i},argument); %#ok<AGROW>
            else
                output{i} = mto_process(operation,input{i},argument);
            end
            if ~iscell(output{i}), output{i} = {output{i}}; end
        end
        if nargout > 1
            info.InputIndex = repelem(1:numel(input),cellfun(@numel,output));
            info.Downsampled = any([details.Downsampled]);
            info.DroppedDec = any([details.DroppedDec]);
            info.PartialDec = any([details.PartialDec]);
            info.UnalignedDec = any([details.UnalignedDec]);
            info.DroppedMetrics = unique([details.DroppedMetrics],'stable');
            info.PartialMetrics = unique([details.PartialMetrics],'stable');
        end
        output = [output{:}];
        return;
    end
end
if nargout < 2
    output = ProcessMTOData(input, operation, argument, options.PreserveHistory);
    return;
end
[output, info] = ProcessMTOData(input, operation, argument, options.PreserveHistory);

if ~iscell(input), input = {input}; end
parts = output;
if ~iscell(parts), parts = {parts}; end
cached = {};
for i = 1:numel(input)
    cached = union(cached, metricNames(input{i}), 'stable');
end
retained = cached;
info.PartialMetrics = {};
for i = 1:numel(parts)
    [~,partial] = readPartialMetrics(parts{i});
    info.PartialMetrics = union(info.PartialMetrics,partial,'stable');
    retained = intersect(retained, [metricNames(parts{i}),partial], 'stable');
end
info.DroppedMetrics = reshape(setdiff(cached,retained,'stable'),1,[]);
info.PartialMetrics = reshape(info.PartialMetrics,1,[]);
if strcmp(operation,'precision')
    % Before and after precision the axes are identical. Compare coverage
    % too, since a retired score may survive on only the unchanged runs.
    [before,old] = readPartialMetrics(input{1});
    [after,new] = readPartialMetrics(output);
    for name = reshape(union(old,new,'stable'),1,[])
        if coverage(input{1},before,old,name{1}) > coverage(output,after,new,name{1})
            info.DroppedMetrics = union(info.DroppedMetrics,name,'stable');
        end
    end
end
end

function count = coverage(data,blocks,names,key)
if any(strcmp(metricNames(data),key))
    count = numel(data.Results);
else
    count = sum(cellfun(@(b)prod(cellfun(@numel,b.Index)),blocks(strcmp(names,key))));
end
end

function items = datasets(input)
items = input(:).';
if ~any(cellfun(@iscell,items)), return; end
for i = 1:numel(items)
    if iscell(items{i}), items{i} = datasets(items{i});
    else, items{i} = {items{i}}; end
end
items = [items{:}];
end

function names = metricNames(data)
names = {};
if isfield(data, 'Metrics') && isstruct(data.Metrics) && isfield(data.Metrics, 'Name')
    names = {data.Metrics.Name};
end
end
