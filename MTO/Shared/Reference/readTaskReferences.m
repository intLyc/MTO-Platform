function [refs, optimum] = readTaskReferences(problem, className)
% Read a live provider once, or interpret saved Optimum without calling Fnc.
% A single row in an old archive does not certify a Pareto front.
optimum = {};
points = {};
live = isa(problem, 'Problem');
if live
    className = class(problem);
    if ismethod(problem, 'getOptimum'), optimum = problem.getOptimum(); end
    if ismethod(problem, 'getRefPoint')
        if isa(problem, 'HVPointProblem')
            points = optimum;
        else
            points = problem.getRefPoint();
        end
        if isnumeric(points) && problem.T == 1, points = {points}; end
        if ~iscell(points) || numel(points) ~= problem.T
            error('MToP:InvalidReference','%s needs one HV point per task.',problem.Name);
        end
    end
elseif isfield(problem, 'Optimum')
    optimum = problem.Optimum;
end
name = char(problem.Name);
refs = repmat(struct('Problem',1,'Name',name,'Task',0,'M',0, ...
    'Front',[],'FrontKind','none','HVPoint',[],'Source','', ...
    'HVSource','','HVLowerBound',[]),1,problem.T);
key = strrep(upper(char(className)),'-','_');
if isempty(key), key = strrep(upper(name),'-','_'); end
pointOnly = ~isempty(regexp(key,'^(OPF_C?MTMO[1-4]|MOSCP2?|SOPM_MTMO[12]|MTSOPM[12])$','once'));
for t = 1:problem.T
    m = problem.M(min(t,end));
    ref = refs(t);
    ref.Task = t;
    ref.M = m;
    ref.Front = zeros(0,m);
    callback = '';
    if (live || isfield(problem,'Fnc')) && iscell(problem.Fnc) && ...
            numel(problem.Fnc)>=t && isa(problem.Fnc{t},'function_handle')
        callback = func2str(problem.Fnc{t});
    end
    identified = ~isempty(className) || ~isempty(callback);
    ref.HVLowerBound = sensorLowerBound(problem,key,t,callback);
    value = [];
    if iscell(optimum) && numel(optimum) >= t
        value = optimum{t};
    elseif isnumeric(optimum) && problem.T == 1
        value = optimum;
    end
    if ~isempty(value) && ~isa(problem, 'HVPointProblem')
        ref.FrontKind = 'unknown';
        ref.Source = 'Unverified Optimum';
        if isnumeric(value) && isreal(value) && ismatrix(value) && ...
                size(value,2) == m && all(isfinite(value),'all')
            if isrow(value) && startsWith(key,'OPF_') && pointOnly && ...
                    (all(value==0) || (value(1)==750 && all(value(2:end)==0)))
                % Older OPF files used these anchors before the HV points
                % were introduced. Do not substitute today's benchmark point.
                ref.Source = 'Unverified historical OPF Optimum';
            elseif isrow(value)
                % A 1.x fixed point survives a display-name change and
                % removal of Fnc. Its coordinates alone never enable IGD.
                ref.HVPoint = value;
                ref.HVSource = 'Optimum';
                ref.FrontKind = 'none';
                ref.Source = 'HV point only';
            elseif ~pointOnly && ~isrow(value) && isLegacyFront(value)
                ref.Front = value;
                % A bare matrix with no provider is not a declaration.
                % The owner can confirm such a set with FrontKind=known.
                if identified
                    ref.FrontKind = 'known';
                    ref.Source = 'Legacy Optimum front';
                    ref.HVPoint = max(value,[],1);
                    ref.HVSource = 'Front maximum';
                end
            end
        end
    end
    if ~isempty(points)
        ref = ApplyMTOReference(ref, struct('HVPoint',points{t},'Source','getRefPoint'));
        if isempty(ref.Front)
            ref.FrontKind = 'none';
            ref.Source = 'HV point only';
        end
    end
    refs(t) = ref;
end
% Stored overrides are task-local data, never paths or live objects.
if ~live && isfield(problem,'ReferenceOverride') && iscell(problem.ReferenceOverride)
    refs = ApplyMTOReference(refs,problem.ReferenceOverride);
end
end

function yes = isLegacyFront(value)
% Preserve the legacy reference-set contract. Duplicated points and stacked
% box corners (a row minimizes every objective) are not evidence of a front.
yes = ~any(all(value == min(value,[],1),2));
end

function lower = sensorLowerBound(p,key,t,callback)
lower = [];
if ~ismember(key,{'MOSCP','MOSCP2'}) || ~hasTaskDimension(p,t), return; end
% A display name alone cannot establish the sensor objective or its bounds.
if ~isa(p,'Problem') && (~contains(callback,'MOSCP_func(') || ...
        ~isfield(p,'Lb') || ~iscell(p.Lb) || numel(p.Lb)<t || ...
        numel(p.Lb{t})~=p.D(t) || ~all(p.Lb{t}(3:3:end)>=0.1))
    return;
end
n = p.D(t)/3;
if n <= 0 || n ~= fix(n), return; end
[~, lower] = sensorHVPoint(key,n);
% The bound on the number of covered points needs the radius ceiling.
if ~isa(p,'Problem') && (~isfield(p,'Ub') || ~iscell(p.Ub) || numel(p.Ub)<t || ...
        numel(p.Ub{t})~=p.D(t) || ~all(p.Ub{t}(3:3:end)<=0.25))
    lower(1) = 0;
end
end

function yes = hasTaskDimension(p,t)
yes = (isa(p,'Problem') || isfield(p,'D')) && numel(p.D)>=t && p.M(min(t,end))==2;
end
