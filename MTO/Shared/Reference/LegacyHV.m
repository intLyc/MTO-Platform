classdef LegacyHV
%LEGACYHV Read historical reference conventions without running a benchmark.
% New problems supply their own getRefPoint and optional getHVLowerBound.
% Only the archive adapter needs to know pre-v2 names and sentinel values.

properties (Constant)
    SuggestionSource = 'MToP sensor default'
    OriginalPoint = [80 40]
    Sensors = {'MOSCP','MOSCP2'}
end

methods (Static)
    function yes = pointOnly(key)
        yes = ~isempty(regexp(key,'^(OPF_C?MTMO[1-4]|MOSCP2?|SOPM_MTMO[12]|MTSOPM[12])$','once'));
    end

    function yes = isAnchor(key,value)
        % Old OPF anchors predate fixed HV points.
        yes = isrow(value) && startsWith(key,'OPF_') && ...
            (all(value == 0) || (value(1) == 750 && all(value(2:end) == 0)));
    end

    function lower = lowerBound(p,key,t,callback)
        % A display name alone cannot establish the bounds of a sensor task.
        lower = [];
        if ~ismember(key,LegacyHV.Sensors) || ~contains(callback,'MOSCP_func(') || ...
                ~isfield(p,'D') || numel(p.D)<t || p.M(min(t,end))~=2 || ...
                ~isfield(p,'Lb') || ~iscell(p.Lb) || numel(p.Lb)<t || ...
                numel(p.Lb{t})~=p.D(t) || ~all(p.Lb{t}(3:3:end)>=0.1)
            return;
        end
        n = p.D(t)/3;
        if n <= 0 || n ~= fix(n), return; end
        [~, lower] = sensorHVPoint(key,n);
        if ~isfield(p,'Ub') || ~iscell(p.Ub) || numel(p.Ub)<t || ...
                numel(p.Ub{t})~=p.D(t) || ~all(p.Ub{t}(3:3:end)<=0.25)
            lower(1) = 0;
        end
    end

    function point = suggestedPoint(data,r)
        point = [];
        if ~isempty(data) && any(strcmpi(r.Name,LegacyHV.Sensors)) && ...
                isequal(r.HVPoint,LegacyHV.OriginalPoint) && ~isempty(r.HVLowerBound) && ...
                ismember(r.HVSource,{'Optimum','Archived HV_RefPoint'})
            point = sensorHVPoint(r.Name,data.Problems(r.Problem).D(r.Task)/3);
        end
    end

    function [points, legacy] = mergePoints(problem)
        % Recognize only the two documented sensor protocols.
        % User-defined points and other problems keep strict Optimum matching.
        points = {};
        legacy = false;
        if ~all(isfield(problem,{'Name','T','M','D','Lb','Ub','Optimum'})) || ...
                ~any(strcmpi(problem.Name,LegacyHV.Sensors)) || ...
                ~iscell(problem.Optimum) || numel(problem.Optimum) ~= problem.T || ...
                ~isnumeric(problem.D) || numel(problem.D) ~= problem.T || ...
                isempty(problem.M) || ~isnumeric(problem.M) || any(problem.M(:) ~= 2) || ...
                ~iscell(problem.Lb) || ~iscell(problem.Ub) || ...
                numel(problem.Lb) ~= problem.T || numel(problem.Ub) ~= problem.T
            return;
        end
        for t = 1:problem.T
            d = problem.D(t);
            if ~isfinite(d) || d < 3 || mod(d,3) || ~isnumeric(problem.Lb{t}) || ...
                    ~isnumeric(problem.Ub{t}) || numel(problem.Lb{t}) ~= d || numel(problem.Ub{t}) ~= d || ...
                    any(problem.Lb{t}(3:3:end) ~= 0.1) || any(problem.Ub{t}(3:3:end) ~= 0.25)
                return;
            end
            if isfield(problem,'Fnc') && iscell(problem.Fnc) && numel(problem.Fnc) >= t && ...
                    isa(problem.Fnc{t},'function_handle') && ~contains(func2str(problem.Fnc{t}),'MOSCP_func(')
                return;
            end
        end
        current = arrayfun(@(d) sensorHVPoint(problem.Name,d/3),problem.D,'UniformOutput',false);
        historical = repmat({LegacyHV.OriginalPoint},size(current));
        if isequal(current,historical), return; end
        legacy = isequal(problem.Optimum,historical);
        if legacy || isequal(problem.Optimum,current), points = current; end
    end

    function data = afterMerge(data,inputs,dimension)
        existing = any(cellfun(@(d) LegacyHV.isMixed(d), inputs));
        if ~existing
            if dimension == 1 || ~isfield(data.Problems,'Name'), return; end
            names = {data.Problems.Name};
            if ~any(cellfun(@(s) any(strcmpi(names,s)), LegacyHV.Sensors)), return; end
        end
        [masks,current] = cellfun(@sensorHistory,inputs,'UniformOutput',false);
        mask = cat(dimension,masks{:});
        % Missing settings are not evidence of a corrected reference.
        if dimension ~= 1, mask = mask & any(cat(2,current{:}),2); end
        data = setSensorHistory(data,mask);
    end

    function data = afterSplit(data,input,indices)
        if LegacyHV.isMixed(input)
            data = setSensorHistory(data,input.Meta.LegacySensorHV(indices{:}));
        end
    end

    function yes = preserve(data,names,indices)
        % Original and corrected scores cannot share one cache entry.
        if ischar(names), names = {names}; end
        yes = false(size(names));
        if ~LegacyHV.isMixed(data), return; end
        yes = cellfun(@(name) strcmp(ReferenceRequirement(name),'point'),names);
        if nargin == 3 && any(yes(:))
            old = data.Meta.LegacySensorHV(indices{:});
            yes = any(any(old,[2 3]) & ~all(old,[2 3]));
        end
    end

    function yes = isMixed(data)
        yes = isfield(data,'Meta') && isstruct(data.Meta) && isscalar(data.Meta) && ...
            isfield(data.Meta,'LegacySensorHV') && islogical(data.Meta.LegacySensorHV) && ...
            isequal(size(data.Meta.LegacySensorHV),size(data.Results)) && ...
            any(data.Meta.LegacySensorHV(:));
    end
end
end

function [mask,current] = sensorHistory(data)
% A previously split or merged source need not carry its original Problems.
mask = false(size(data.Results));
current = false(numel(data.Problems),1);
if LegacyHV.isMixed(data), mask = data.Meta.LegacySensorHV; end
for p = 1:numel(data.Problems)
    [points, legacy] = LegacyHV.mergePoints(data.Problems(p));
    current(p) = ~isempty(points) && ~legacy;
    if legacy, mask(p,:,:) = true; end
end
end

function data = setSensorHistory(data,mask)
% Mixed rows use the current point for all competitors. Retain one bit per
% record only while necessary to restore the original point on a split.
if isfield(data,'Meta') && isstruct(data.Meta) && isfield(data.Meta,'LegacySensorHV')
    data.Meta = rmfield(data.Meta,'LegacySensorHV');
end
for p = find(any(reshape(mask,size(mask,1),[]),2)).'
    points = LegacyHV.mergePoints(data.Problems(p));
    if isempty(points)
        mask(p,:,:) = false;
    elseif all(mask(p,:,:),'all')
        data.Problems(p).Optimum = repmat({LegacyHV.OriginalPoint},size(points));
        mask(p,:,:) = false;
    else
        data.Problems(p).Optimum = points;
    end
end
if any(mask(:)), data.Meta.LegacySensorHV = mask; end
end
