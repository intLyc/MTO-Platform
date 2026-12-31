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
pointOnly = ~live && LegacyHV.pointOnly(key);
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
    if live && ismethod(problem,'getHVLowerBound')
        lower = problem.getHVLowerBound(t);
        if ~isempty(lower)
            validateattributes(lower,{'numeric'},{'row','numel',m,'finite','real'},'getHVLowerBound');
            ref.HVLowerBound = lower;
        end
    elseif ~live && isfield(problem,'HVLowerBound') && iscell(problem.HVLowerBound) && ...
            numel(problem.HVLowerBound)>=t && ~isempty(problem.HVLowerBound{t})
        lower = problem.HVLowerBound{t};
        if isnumeric(lower) && isreal(lower) && isrow(lower) && numel(lower)==m && all(isfinite(lower))
            ref.HVLowerBound = lower;
        end
    elseif ~live
        ref.HVLowerBound = LegacyHV.lowerBound(problem,key,t,callback);
    end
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
            if pointOnly && LegacyHV.isAnchor(key,value)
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
