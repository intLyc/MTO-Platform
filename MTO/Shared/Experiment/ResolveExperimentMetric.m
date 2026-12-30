function [result, data, cached] = ResolveExperimentMetric(data, name, parallel, refs)
% Resolve a catalog metric once and keep the Experiment module's cache format.
pareto = ~isempty(ReferenceRequirement(name));
if nargin < 4 || isempty(refs)
    refs = [];
    if pareto, refs = ResolveMTOReference(data); end
end
[result,index] = FindMetricCache(data,name,refs);
cached = ~isempty(result);
if cached, return; end
stamp = MetricProvenance(data,name,parallel,refs);
if pareto
    result = feval(name,data,parallel,refs);
else
    result = feval(name,data,parallel);
end
% A mixed sensor comparison uses the corrected box for every run. The
% original measurements must remain available if the sources are split.
if strcmp(name,'HV_RefPoint') && hasMixedSensorHV(data)
    return;
end
[data,blocks] = takePartialMetrics(data,{name});
for i = 1:numel(blocks)
    % A normal request can complete a mixed archive. A forced refresh or a
    % reference override supplies a working copy without the old blocks.
    [result,reused] = restoreMeasurements(result,blocks{i},data,refs);
    if reused, stamp = []; end
end
if ~isempty(stamp)
    data.Meta.MetricCache.(name) = stamp;
elseif ~isempty(MetricProvenance(data,name))
    data.Meta.MetricCache = rmfield(data.Meta.MetricCache,name);
end
stored = result;
if strcmp(name,'HV_RefPoint') && ~isempty(refs)
    % Keep the actual point in the 1.x cache location, even when a digest is
    % available. A mixed-version merge may have no common provenance stamp.
    stored.ParetoData.Optimum = {refs.HVPoint};
end
if ~isfield(data,'Metrics') || isempty(data.Metrics)
    data.Metrics = struct('Name',name,'Result',stored);
else
    if isempty(index), index = numel(data.Metrics)+1; end
    data.Metrics(index).Name = name;
    data.Metrics(index).Result = stored;
end
end

function [result,reused] = restoreMeasurements(result,block,data,refs)
% Preserve measured cells, including historical Monte Carlo estimates.
% Never attribute a mixed result to the implementation that filled the gaps.
reused = false;
if isempty(result.TableData) || (isfield(result,'IsRelative') && result.IsRelative), return; end
idx = block.Index;
if size(result.TableData,3) ~= data.Reps
    % A repetition summary can only be reused over its original runs.
    if numel(idx{3}) ~= data.Reps, return; end
    idx{3} = 1;
end
localRefs = selectProblemReferences(refs,idx{1});
name = block.Entry.Name;
slice.Metrics = block.Entry;
if ~isempty(block.Stamp), slice.Meta.MetricCache.(name) = block.Stamp; end
old = FindMetricCache(slice,name,localRefs);
if isempty(old), return; end
idx{1} = metricProblemRows(data.Problems,numel(result.RowName),idx{1});
if ~isequal(size(old.TableData),size(result.TableData(idx{:}))), return; end
if isfield(old,'ConvergeData') && isfield(result,'ConvergeData')
    width = size(result.ConvergeData.Y,4);
    n = size(old.ConvergeData.Y,4);
    if n == 0 || n > width || ~isequal(size(old.ConvergeData.X),size(old.ConvergeData.Y)) || ...
            ~isequal(size(old.ConvergeData.Y),size(result.ConvergeData.Y(idx{:},1:n)))
        return;
    end
    ids = [1:n,repmat(n,1,width-n)];
    result.ConvergeData.X(idx{:},:) = old.ConvergeData.X(:,:,:,ids);
    result.ConvergeData.Y(idx{:},:) = old.ConvergeData.Y(:,:,:,ids);
end
if isfield(old,'ParetoData') && isfield(result,'ParetoData') && isfield(old.ParetoData,'Obj') && ...
        isequal(size(old.ParetoData.Obj),size(result.ParetoData.Obj(idx{:})))
    result.ParetoData.Obj(idx{:}) = old.ParetoData.Obj;
end
result.TableData(idx{:}) = old.TableData;
reused = true;
end
