function [refs, spec] = ApplyMTOReference(refs, spec)
% Overlay explicit task references. Never propagate one task's front to another.
if isempty(spec), return; end
if ischar(spec) || isStringScalar(spec)
    spec = jsondecode(fileread(char(spec),'Encoding','UTF-8'));
elseif isa(spec,'Problem')
    spec = spec.getReference();
end
% JSON arrays whose objects have different fields decode to cell arrays.
if isstruct(spec), spec = num2cell(spec); end
if isempty(refs) || ~iscell(spec) || isempty(spec) || ~isvector(spec) || ...
        ~all(cellfun(@(s) isstruct(s) && isscalar(s),spec))
    error('MToP:InvalidReference','Expected a nonempty reference structure for multi-objective tasks.');
end
allowed = {'Problem','Name','Task','M','Front','FrontKind','HVPoint','Source','HVSource','HVLowerBound'};
used = false(1,numel(refs));
for i = 1:numel(spec)
    s = spec{i};
    extra = setdiff(fieldnames(s),allowed);
    if ~isempty(extra)
        error('MToP:InvalidReference','Unknown reference field "%s".',extra{1});
    end
    index = matchTasks(refs,s,i,numel(spec));
    if isempty(index) || any(used(index))
        error('MToP:InvalidReference','Reference %d has no matching task or duplicates a previous override.',i);
    end
    used(index) = true;
    for j = index
        refs(j) = applyOne(refs(j),s);
    end
end
end

function index = matchTasks(refs,s,i,n)
target = true(1,numel(refs));
keyed = false;
for key = {'Problem','Task'}
    k = key{1};
    if isfield(s,k) && ~isempty(s.(k))
        if ~isnumeric(s.(k)) || ~isscalar(s.(k)) || ~isreal(s.(k)) || ~isfinite(s.(k)) || s.(k)<1 || s.(k)~=fix(s.(k))
            error('MToP:InvalidReference','%s must be a positive integer.',k);
        end
        target = target & [refs.(k)] == s.(k);
        keyed = true;
    end
end
if isfield(s,'Name') && ~isempty(s.Name)
    mustBeTextScalar(s.Name);
    target = target & strcmp({refs.Name},s.Name);
    keyed = true;
end
if ~keyed && n == numel(refs)
    index = i;
else
    index = find(target);
    if numel(index)>1 && (numel(unique([refs(index).Problem]))>1 || ...
            ~isfield(s,'HVPoint') || isfield(s,'Front') && ~isempty(s.Front))
        error('MToP:InvalidReference','Select an unambiguous Problem and Task for reference %d.',i);
    end
end
end

function r = applyOne(r,s)
label = sprintf('%s T%d',r.Name,r.Task);
if isfield(s,'M') && ~isempty(s.M) && ~isequal(s.M,r.M)
    error('MToP:InvalidReference','%s has %d objectives.',label,r.M);
end
if ~any(isfield(s,{'Front','HVPoint','FrontKind'}))
    error('MToP:InvalidReference','%s needs Front, FrontKind or HVPoint.',label);
end
source = 'User';
if isfield(s,'Source') && ~isempty(s.Source)
    mustBeTextScalar(s.Source);
    source = char(s.Source);
end
if isfield(s,'Front') || isfield(s,'FrontKind')
    if isfield(s,'Front')
        r.Front = matrix(s.Front,r.M,'Front',label);
    end
    if isfield(s,'FrontKind') && ~isempty(s.FrontKind)
        mustBeTextScalar(s.FrontKind);
        r.FrontKind = lower(char(s.FrontKind));
    elseif isempty(r.Front)
        r.FrontKind = 'none';
    elseif isrow(r.Front)
        error('MToP:InvalidReference','%s needs FrontKind="known" for a certified singleton front. Use HVPoint for a fixed point.',label);
    else
        r.FrontKind = 'known';
    end
    if ~ismember(r.FrontKind,{'known','none','empirical','unknown'}) || ...
            (strcmp(r.FrontKind,'known') && isempty(r.Front)) || ...
            (strcmp(r.FrontKind,'none') && ~isempty(r.Front))
        error('MToP:InvalidReference','%s has inconsistent Front and FrontKind.',label);
    end
    if strcmp(r.FrontKind,'known') && size(r.Front,1)>1 && all(r.Front==r.Front(1,:),'all')
        error('MToP:InvalidReference','%s repeats a single point. Declare a certified singleton explicitly.',label);
    end
    r.Source = source;
    if strcmp(r.HVSource,'Front maximum')
        r.HVPoint = [];
        r.HVSource = '';
    end
end
if isfield(s,'HVPoint')
    point = matrix(s.HVPoint,r.M,'HVPoint',label);
    if ~isempty(point) && ~isrow(point)
        error('MToP:InvalidReference','%s needs one HV point, not a set.',label);
    end
    r.HVPoint = point;
    r.HVSource = source;
    if isempty(point)
        r.HVPoint = [];
        r.HVSource = '';
    elseif isfield(s,'HVSource') && ~isempty(s.HVSource)
        mustBeTextScalar(s.HVSource);
        r.HVSource = char(s.HVSource);
    end
end
end

function x = matrix(x,m,key,label)
if isempty(x), x = zeros(0,m); return; end
% jsondecode represents a flat JSON array as a column vector.
if isvector(x) && numel(x)==m, x = reshape(x,1,m); end
if ~isnumeric(x) || ~ismatrix(x) || ~isreal(x) || size(x,2)~=m || any(~isfinite(x),'all')
    error('MToP:InvalidReference','%s %s must be a finite real matrix with %d columns.',label,key,m);
end
x = double(x);
end
