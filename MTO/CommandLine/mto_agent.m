function response = mto_agent(request, applications)
%MTO_AGENT Execute one typed request from MATLAB or a UTF-8 JSON file.
%   schema = mto_agent();
%   reply = mto_agent('Benchmark.json');
%   reply = mto_agent('Solve.json',struct('Plant',@plantFactory));
%   With no output argument, prints JSON and raises on failure for -batch.
%   Use trusted data and project code. Requests never contain MATLAB code.
if nargin < 1, request = struct('Action','describe'); end
if nargin < 2, applications = struct(); end
session = mto_session(); %#ok<NASGU>
reply = struct('Ok',false,'Version',mto_version(),'Action','','Result',[], ...
    'Warnings',{{}},'Error',[],'ManifestFile','');
folder = '';
try
    schema = mto_actions();
    base = pwd;
    if ischar(request) || isStringScalar(request)
        if strcmpi(request,'describe')
            request = struct('Action','describe');
        else
            file = resolvePath(base,request);
            base = fileparts(file);
            request = jsondecode(fileread(file,'Encoding','UTF-8'));
        end
    end
    if ~isstruct(request) || ~isscalar(request) || ~isfield(request,'Action')
        error('MToP:Configuration','Supply one JSON object with an Action.');
    end
    mustBeTextScalar(request.Action);
    key = lower(char(request.Action));
    reply.Action = key;
    if ~isfield(schema,key), error('MToP:UnknownAction','Unknown action "%s".',key); end
    fields = schema.(key);
    mto_check_fields(request,[{'Action'},fields.Required,fields.Optional],key);
    missing = setdiff(fields.Required,fieldnames(request));
    if ~isempty(missing), error('MToP:Configuration','Missing fields: %s.',strjoin(missing,', ')); end
    opt = rmfield(request,'Action');
    if ismember('OutputDir',fields.Optional)
        out = 'Results';
        if isfield(opt,'OutputDir'), out = opt.OutputDir; opt = rmfield(opt,'OutputDir'); end
        target = resolvePath(base,out);
        if isfile(target) || isfolder(target)
            error('MToP:FileExists','Choose a fresh OutputDir: %s.',target);
        end
        if strcmp(key,'validate')
            opt.OutputDir = target;
        else
            [ok,msg,id] = mkdir(target);
            if ~ok || ~isempty(id), error('MToP:OutputFolder','%s: %s',target,msg); end
            folder = target;
            reply.ManifestFile = fullfile(folder,'Manifest.json');
        end
    end
    % Capture messages from legacy solvers without evaluating request text.
    invoke = @() dispatch(key,opt,base,folder,applications,schema); %#ok<NASGU>
    [transcript,reply.Result,reply.Warnings] = evalc('invoke()');
    reply.Ok = true;
catch err
    reply.Error = failure(err);
    transcript = '';
end
if ~isempty(folder)
    try
        manifest = reply;
        manifest.Request = request;
        manifest.MATLAB = version('-release');
        if ~isempty(transcript), manifest.Log = transcript; end
        writeManifest(reply.ManifestFile,manifest);
    catch err
        reply.Ok = false;
        reply.ManifestFile = '';
        if isempty(reply.Error), reply.Error = failure(err); else, reply.Warnings{end+1} = err.message; end
    end
end
if nargout
    response = reply;
else
    fprintf('%s\n',jsonencode(reply));
    if ~reply.Ok, error('MToP:AgentFailed','%s',reply.Error.Message); end
end
end

function [result,warnings] = dispatch(key,opt,base,folder,applications,schema)
warnings = {};
switch key
    case 'describe'
        result.Actions = schema;
        result.Kinds = {'Algorithms','Problems','Metrics'};
        result.Defaults = struct('Reps',1,'Global_Seed',2333,'Results_Num',50,...
            'Par_Flag',false,'Save_Dec',false,'OutputDir','Results');
        result.Example = struct('Action','validate','Algorithms',{{'MFEA','MFDE'}},...
            'Problems',struct('Name','CMT1','N',16,'maxFE',384),'Reps',3);
        result.Paths = 'Relative to the request file or the MATLAB caller. Use a new OutputDir.';
    case 'list'
        args = namedargs2cell(rmfield(opt,'Kind'));
        entries = mto_list(opt.Kind,args{:});
        result = struct('Count',numel(entries),'Entries',{num2cell(entries)});
    case 'info'
        args = {};
        if isfield(opt,'Kind'), args = {opt.Kind}; end
        [result,object] = mto_info(opt.Name,args{:});
        if ~isempty(object), result.Parameters = ExperimentParameters(object); end
    case 'doctor'
        result = mto_doctor();
        warnings = result.Warnings;
    case 'validate'
        result = mto_validate(opt);
        warnings = result.Warnings;
    case 'run'
        args = namedargs2cell(rmfield(opt,{'Algorithms','Problems'}));
        file = fullfile(folder,'MTOData.mat');
        [data,plan] = mto_run(opt.Algorithms,opt.Problems,args{:},'Save_Name',file);
        result = struct('Completed',numel(data.Results),'Failed',0,'DataFile',file,...
            'Plan',plan,'Seeds',data.Meta.Random.Seeds,'StopFE',[data.Meta.History.StopFE]);
        warnings = plan.Warnings;
    case 'solve'
        problem = mto_application(applications,opt.Application);
        args = namedargs2cell(rmfield(opt,{'Algorithm','Application'}));
        file = fullfile(folder,'MTOData.mat');
        [x,f,info] = mto_solve(opt.Algorithm,problem,args{:},'Save_Name',file);
        result = struct('X',{x},'F',{f},'Feasible',info.Feasible,'FE',info.FE,'DataFile',file);
        warnings = info.Warnings;
    case 'inspect'
        result = mto_inspect(resolvePath(base,opt.Input));
    case 'replay'
        args = namedargs2cell(rmfield(opt,'Input'));
        result = mto_replay(resolvePath(base,opt.Input),args{:},'Applications',applications);
        warnings = result.EnvironmentDifferences;
    case 'process'
        if strcmpi(opt.Operation,'Merge') || iscell(opt.Input) || ...
                (isstring(opt.Input) && ~isscalar(opt.Input))
            paths = cellstr(opt.Input);
            data = cellfun(@(f)mto_load(resolvePath(base,f)),paths,'UniformOutput',false);
        else
            data = mto_load(resolvePath(base,opt.Input));
        end
        args = namedargs2cell(rmfield(opt,{'Input','Operation','Argument'}));
        [out,changes] = mto_process(opt.Operation,data,opt.Argument,args{:});
        if strcmpi(opt.Operation,'Merge') && iscell(out)
            warnings{end+1} = sprintf('Partial overlap. Saved %d datasets. See Changes.Groups for input indices.',numel(out));
        end
        if ~iscell(out), out = {out}; end
        result.Changes = changes;
        result.Files = cell(1,numel(out));
        for i = 1:numel(out)
            file = 'MTOData.mat';
            if numel(out)>1, file = sprintf('MTOData-%d.mat',i); end
            result.Files{i} = mto_save(out{i},fullfile(folder,file));
        end
    case {'metric','report'}
        data = mto_load(resolvePath(base,opt.Input));
        opt = rmfield(opt,'Input');
        seed = 2333;
        if isfield(opt,'Global_Seed'), seed = opt.Global_Seed; opt = rmfield(opt,'Global_Seed'); end
        validateattributes(seed,{'numeric'},{'scalar','integer','>=',0,'<',2^32});
        rng(seed,'threefry');
        if isfield(opt,'Parallel') && opt.Parallel && any([data.Problems.M] >= 5)
            warnings{end+1} = 'Parallel Monte Carlo metrics also depend on worker streams.';
        end
        if strcmp(key,'metric')
            args = namedargs2cell(rmfield(opt,'Metrics'));
            [values,data,hits] = mto_metric(data,opt.Metrics,args{:});
            if ~iscell(values), values = {values}; end
            result.CacheHits = hits;
            for i = 1:numel(values)
                r = values{i};
                result.Metrics(i) = struct('Name',r.Name,'RowName',{r.RowName}, ...
                    'ColumnName',{r.ColumnName},'Direction',r.Metric,'TableData',r.TableData);
            end
            result.DataFile = mto_save(data,fullfile(folder,'MTOData.mat'));
        else
            args = namedargs2cell(opt);
            report = mto_report(data,args{:},'OutputDir',folder);
            result = struct('SummaryFile',report.SummaryFile,'ReportFile',report.ReportFile,...
                'Files',{report.Files},'Skipped',{report.Skipped},'CacheHits',report.CacheHits);
        end
        result.AnalysisSeed = seed;
end
end

function path = resolvePath(base,value)
mustBeTextScalar(value);
path = char(value);
if isempty(path), error('MToP:Path','A filename or folder is required.'); end
if ~startsWith(path,filesep) && ~(ispc && ~isempty(regexp(path,'^[A-Za-z]:[\\/]|^/', 'once')))
    path = fullfile(base,path);
end
end

function detail = failure(err)
detail = struct('Identifier',err.identifier,'Message',err.message);
if isempty(detail.Identifier), detail.Identifier = 'MToP:Failed'; end
end

function writeManifest(file,value)
temporary = [tempname(fileparts(file)) '.json'];
fid = fopen(temporary,'w','n','UTF-8');
if fid < 0, error('MToP:WriteManifest','Cannot create a manifest at %s.',file); end
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',jsonencode(value,'PrettyPrint',true));
clear cleanup;
[ok,msg] = movefile(temporary,file);
if ~ok, error('MToP:WriteManifest','%s',msg); end
end
