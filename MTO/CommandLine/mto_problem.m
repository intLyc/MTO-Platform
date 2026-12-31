function problem = mto_problem(source, varargin)
%MTO_PROBLEM Construct a catalog problem or adapt bounded real-space tasks.
%   P = mto_problem('CMT1','N',16,'maxFE',384);
%   P = mto_problem(@(X)sum(X.^2,2),[-1 -1],[1 1],'N',20,'maxFE',500);
%   P = mto_problem(tasks,'Name','Plant','Version','1','InputFiles',{'input.mat'});
%   Tasks require Fnc, Lb and Ub. Optional task fields are M, Constraint,
%   Optimum, Reference and Vectorized. Use Vectorized=false for one call per sample.
%   Reference.Front and Reference.HVPoint have independent meanings.
%   mto_run and mto_solve preserve both in MTOData. Pass 'Reference',P
%   to mto_metric or mto_report to override an archive for one analysis.
session = mto_session(); %#ok<NASGU>
if ischar(source) || isStringScalar(source)
    parser = inputParser;
    parser.PartialMatching = false;
    addParameter(parser,'Parameters',struct());
    addParameter(parser,'N',[]);
    addParameter(parser,'maxFE',[]);
    addParameter(parser,'Reference',[]);
    parse(parser,varargin{:});
    spec = parser.Results;
    spec.Name = source;
    spec = rmfield(spec,parser.UsingDefaults);
    if isfield(spec,'Reference'), spec = rmfield(spec,'Reference'); end
    objects = mto_resolve(spec,'Problems');
    problem = objects{1};
    if ~isempty(parser.Results.Reference), problem.setReference(parser.Results.Reference); end
    return;
end
if isa(source,'function_handle')
    if numel(varargin) < 2, error('MToP:Bounds','Supply lower and upper bounds.'); end
    source = struct('Fnc',source,'Lb',varargin{1},'Ub',varargin{2});
    varargin(1:2) = [];
end
if ~isstruct(source) || isempty(source) || ~isvector(source)
    error('MToP:Tasks','Supply a problem name, a function and bounds, or a task structure array.');
end
parser = inputParser;
parser.PartialMatching = false;
addParameter(parser,'Name','Application',@(s) (ischar(s) && isrow(s) || isStringScalar(s)) && strlength(s)>0);
addParameter(parser,'Version','',@(s) ischar(s) || isStringScalar(s));
addParameter(parser,'InputFiles',{},@(v) ischar(v) || isstring(v) || iscellstr(v));
addParameter(parser,'N',100);
addParameter(parser,'maxFE',10000);
addParameter(parser,'M',1);
addParameter(parser,'Constraint',[]);
addParameter(parser,'Optimum',[]);
addParameter(parser,'Reference',[]);
addParameter(parser,'Vectorized',true);
parse(parser,varargin{:});
opt = parser.Results;
validateattributes(opt.N,{'numeric'},{'positive','integer','finite','scalar'});
validateattributes(opt.maxFE,{'numeric'},{'positive','integer','finite','scalar'});
% Bind relative inputs to the application folder before another caller
% changes the working directory. Metadata still stores only name and digest.
opt.InputFiles = cellstr(opt.InputFiles);
for i = 1:numel(opt.InputFiles)
    file = opt.InputFiles{i};
    if ~isfile(file), error('MToP:MissingFile','Missing application input: %s.',file); end
    [ok,info] = fileattrib(file);
    if ~ok || ~isscalar(info), error('MToP:MissingFile','Cannot resolve application input: %s.',file); end
    opt.InputFiles{i} = info.Name;
end
tasks = source(:).';
fields = {'M','Constraint','Optimum','Vectorized'};
for i = 1:numel(tasks)
    t = tasks(i);
    mto_check_fields(t,[{'Fnc','Lb','Ub','Reference'},fields],'task');
    if ~all(isfield(t,{'Fnc','Lb','Ub'})) || ~isa(t.Fnc,'function_handle')
        error('MToP:TaskFunction','Task %d needs Fnc, Lb and Ub.',i);
    end
    for key = fields
        name = key{1};
        if ~isfield(t,name) || isempty(t.(name)), tasks(i).(name) = opt.(name); end
    end
    t = tasks(i);
    validateattributes(t.Lb,{'numeric'},{'real','finite','nonempty','vector'});
    validateattributes(t.Ub,{'numeric'},{'real','finite','vector','numel',numel(t.Lb)});
    if any(t.Lb(:) > t.Ub(:)), error('MToP:Bounds','Lower bounds exceed upper bounds for task %d.',i); end
    tasks(i).Lb = double(t.Lb(:).');
    tasks(i).Ub = double(t.Ub(:).');
    validateattributes(t.M,{'numeric'},{'scalar','positive','integer','finite'});
    validateattributes(t.Vectorized,{'logical','numeric'},{'scalar','binary'});
    if ~isempty(t.Constraint) && ~isa(t.Constraint,'function_handle')
        error('MToP:TaskConstraint','Supply a constraint handle or [] for task %d.',i);
    end
    if isempty(t.Optimum)
        tasks(i).Optimum = zeros(0,t.M);
    else
        validateattributes(t.Optimum,{'numeric'},{'2d','ncols',t.M,'real','finite'});
    end
end
if any([tasks.M] == 1) && any([tasks.M] > 1)
    error('MToP:MixedObjectives','Use separate problems for single- and multi-objective tasks.');
end
problem = FunctionProblem(tasks,opt);
if isfield(tasks,'Reference') && any(~cellfun(@isempty,{tasks.Reference}))
    if ~isempty(opt.Reference)
        error('MToP:InvalidReference','Specify task references or a problem Reference, not both.');
    end
    refs = problem.getReference();
    for i = 1:numel(tasks)
        refs(i) = ApplyMTOReference(refs(i),tasks(i).Reference);
    end
    problem.setReference(refs);
elseif ~isempty(opt.Reference)
    problem.setReference(opt.Reference);
end
end
