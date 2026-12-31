function meta = CreateExperimentMeta(data, problems, algorithms, mode, seeds, parallel, count, saveDec)
%CREATEEXPERIMENTMETA Capture experiment settings before the first run.
state = rng;
cleanup = onCleanup(@() rng(state));
meta.SchemaVersion = 2;
meta.PlatformVersion = mto_version();
meta.MATLABVersion = version('-release');
meta.CreatedAt = char(datetime('now', 'TimeZone', 'UTC', 'Format', "yyyy-MM-dd'T'HH:mm:ss'Z'"));
meta.RunMode = mode;
meta.Environment.Platform = computer;
meta.Environment.MATLAB = version;
meta.Environment.Statistics = ver('stats');
meta.Environment.Parallel = ver('parallel');
meta.Environment.AlgorithmSHA256 = MToPFileDigest(which('Algorithm'));
meta.Environment.ProblemSHA256 = MToPFileDigest(which('Problem'));
% Fingerprint the active implementations. Historical records still resolve
% their 1.x keys through the compatibility folder during replay checks.
for name = {'Initialization_MF','Initialization_MF_MO',...
        'Initialization_MF_One','Initialization_One','Selection_MF',...
        'Individual','initializePopulations','clipNormalizedDecisions','BoundaryRandomReset',...
        'simulatedBinaryCrossover','polynomialMutation','binomialCrossover','exponentialCrossover',...
        'generateGAOffspring','generateDEOffspring','selectTournamentIndices',...
        'replacePairwise','selectEliteSurvivors','bestByFeasibility','rankByFeasibility',...
        'rankByEpsilon','generateUniformPoints','sortNondominated',...
        'RecordAlgorithmResult','FinalizeAlgorithmResult','BufferedResultIndices','SampleResultByFE'}
    meta.Environment.SharedSHA256.(name{1}) = MToPFileDigest(which(name{1}));
end
meta.Random.Generator = '';
meta.Random.Seeds = seeds;
if ~isempty(seeds), meta.Random.Generator = 'threefry'; end
meta.Experiment.Parallel = logical(parallel);
meta.Experiment.ResultsNum = count;
meta.Experiment.SaveDec = logical(saveDec);
meta.Experiment.Problems = describe(problems, data.Problems);
meta.Experiment.Algorithms = describe(algorithms, data.Algorithms);
meta.Processing = {};
end

function entries = describe(objects, descriptors)
classes = cellfun(@class, objects(:).', 'UniformOutput', false);
entries = struct('Class', classes, 'Name', {descriptors.Name});
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
cache = [];
for i = 1:numel(objects)
    object = objects{i};
    file = which(classes{i});
    entries(i).SHA256 = MToPFileDigest(file);
    entries(i).Parameters = [];
    entries(i).Application = [];
    if isa(object,'FunctionProblem')
        entries(i).Application = object.describe();
    elseif isfield(descriptors,'Para')
        entries(i).Parameters = ExperimentParameters(object,descriptors(i).Para);
    elseif startsWith(file,[fullfile(root,'Problems') filesep])
        % Do not invoke additional methods on unknown user-supplied classes.
        entries(i).Parameters = ExperimentParameters(object);
        if strcmp(classes{i},'PKACP')
            entries(i).TaskParameters = object.TaskParameters;
        end
    end
    if isa(object,'Problem')
        helpers = benchmarkHelpers(object,classes{i});
    else
        helpers = algorithmHelpers(object,classes{i});
    end
    % A preset can inherit its entire implementation from a shared base.
    % Algorithm and Problem already have dedicated environment checksums.
    if isa(object,'Problem') || isa(object,'Algorithm')
        helpers = [helpers, inheritedSources(metaclass(object))];
    end
    if ~isempty(helpers)
        [entries(i).Helpers,cache] = experimentSourceDigests(helpers,cache);
    end
end
end

function names = inheritedSources(type)
names = {};
for k = 1:numel(type.SuperclassList)
    parent = type.SuperclassList(k);
    if ismember(parent.Name,{'Algorithm','Problem','handle'}), continue; end
    names = [names, {parent.Name}, inheritedSources(parent)]; %#ok<AGROW>
end
end

function helpers = algorithmHelpers(object,className)
helpers = {};
if ismember(className,{'CEDE_DRL','SSLT_DE','SSLT_GA'})
    prefix = 'SSLT';
    if strcmp(className,'CEDE_DRL'), prefix = 'CEDE_DRL'; end
    helpers = {[prefix '_TrainModel'],[prefix '_UpdateModel'],...
        'trainDropoutNetwork','predictDropoutNetwork','Estimate','dropout','iniA','MgaussRandom'};
elseif strcmp(className,'CMO_LKT')
    helpers = {'Generation1_tasks_all_best','Generation2_tasks_all_best',...
        'mutation1_tasks_all_best','mutation2_tasks_all_best',...
        'Em_bijiao12_tasks_all_best','Em_bijiao21_tasks_all_best','sort_E'};
end
% Shared operations that affect the experiment even when a class file
% and its 1.x forwarding methods are unchanged.
switch className
    case {'EMaTO_MKT','MO_EMaTO_MKT'}
        helpers = {'Individual_MKT'};
    case {'SSLT_DE','SSLT_GA'}
        helpers{end+1} = 'Individual_DE';
    case {'KR_MTEA','MTEA_HKTS'}
        helpers = [helpers, {'Individual_DE','selectSourceTask','matchTransferVariables','transferMappedDecisions'}];
    case 'KR_AMTEA'
        helpers{end+1} = 'KR_AMTEA_Map';
    case {'EMEA','MO_EMEA','AEMEA'}
        helpers{end+1} = 'mapEliteDecisions';
    case {'CORCO','CCEF_ECHT','CEDE_DRL'}
        helpers = [helpers, {'compareConstraintLeaders','generateConstraintWeights','BoundaryReflectRandom'}];
        if ~strcmp(className,'CORCO')
            helpers = [helpers, {'Individual_DE','Individual_DE44'}];
        end
    case {'SMS_EMOA','MSEA'}
        helpers{end+1} = 'updateFrontRanks';
    case {'DE','rank_DE'}
        helpers{end+1} = 'runPairwiseDE';
    case {'jDE','rank_jDE'}
        helpers = {'runPairwiseDE','Individual_DE'};
    case {'JADE','L_SHADE','SHADE'}
        helpers = {'generatePBestOffspring','mutateCurrentToPBest','Individual_DE','BoundaryMidpoint'};
        if strcmp(className,'JADE'), helpers = [helpers, {'cauchyrnd','cauchyinv'}]; end
    case {'LSHADE44','VMCH'}
        helpers = {'generateDE44Offspring','mutateCurrentToPBest','Individual_DE','Individual_DE44'};
        if strcmp(className,'VMCH'), helpers{end+1} = 'cal_SP'; end
    case {'BoKTDE','BoKTGA'}
        helpers = {'runBoKTEvolution','mvgkl'};
    case {'MES_RET','sep_MES_RET'}
        helpers = {'runMESRET','initializeMESPopulation','computeMESFitnessReward',...
            'evaluateAndRankMESSamples','RouletteSelection'};
    case {'MaTDE','MO_MaTDE','AMaTDE'}
        helpers = {'Individual_DE'};
    case {'MTEA_PAE','MO_MTEA_PAE'}
        helpers = {'Individual_PAE','NFC','kernelmatrix'};
    case {'MFEA_II','MO_MFEA_II'}
        helpers = {'Individual_MF','learnRMP'};
    case {'MFEA','MO_MFEA','MFDE','AMFEA','EMT_PD','G_MFEA','LDA_MFEA','MFEA_GHS','TLTLA'}
        helpers = {'Individual_MF'};
    case 'MO_CMA_ES'
        helpers = {'Individual_MOCMA','CrowdingDistance'};
end
if ismember(className,{'NSGA_II','NSGA_II_DE','AMT_NSGA_II','MO_EMEA','MO_EMaTO_MKT',...
        'MO_MFEA','MO_MFEA_II','MO_MTEA_SaO','MO_MaTDE','MO_SBO','MM_DE','MOMFEA_SADE',...
        'KR_MTEA','MTEA_HKTS','EMT_ET','EMT_GS','EMT_PD'})
    helpers = [helpers, {'NSGA2Sort','CrowdingDistance'}];
end
if ismember(className,{'SPEA2','SPEA2_DE','CCMO','CMOCSO','MO_EMEA','MO_MTEA_PAE',...
        'MO_MTEA_SaO','EMT_MSKT','MMTO_ETA','MMTO_TGT','MTDE_MKTA','MTEA_DCK'})
    helpers{end+1} = 'Selection_SPEA2';
end
if isa(object,'StreamAlgorithm')
    if isa(object,'SequentialStreamAlgorithm')
        helpers{end+1} = 'StreamEvaluateBatch';
    elseif ismember(className,{'AAEMTO','ABoKTDE','AEMEA','AMFEA','AMTEA_AD','AMTEA_SaO','AMaTDE'})
        helpers = [helpers, {'StreamInitializePopulation','StreamEvaluateBatch','StreamFitnessRoulette'}];
        if ismember(className,{'AEMEA','AMTEA_SaO'}), helpers{end+1} = 'StreamFECheckpoint'; end
    end
end
if ismember(className,{'CMA_ES','sep_CMA_ES','IPOP_CMA_ES','ATNG_SNES','DES','GemNES',...
        'LES','MTES','OpenAI_ES','R1_NES','SBCMAES','sep_SBCMAES','SNES','TNG_SNES',...
        'TNG_SNES_EP','TNG_xNES','xNES','xNES_as'})
    helpers = [helpers, {'RankWithBoundaryHandling','BoundaryViolation','initESMean'}];
    if ~strcmp(className,'DES'), helpers{end+1} = 'initESSigmaScale'; end
elseif isa(object,'AsyncCMAStream') || ismember(className,{'MES_RET','sep_MES_RET','MTES_KG','sep_MTES_KG'})
    helpers = [helpers, {'BoundaryViolation','initESMean','initESSigmaScale'}];
end
end

function helpers = benchmarkHelpers(problem,className)
% Keep builders separate from the evaluators selected by a numbered suite.
helpers = {};
suite = regexprep(className,'\d+$','');
switch suite
    case 'MaT_CEC17_SO'
        helpers = {'benchmark_CEC17_SO'};
    case 'MaT_CEC20_RWCO'
        % This many-task variant sets its own FE budget and task bounds.
        helpers = {'benchmark_CEC20_RWCO','CEC20_RWCO_Func'};
    case {'AMTSO_Case1_P','AMTSO_Case2_P'}
        helpers = {'benchmark_CEC17_MTSO'};
    case 'AMaTSO'
        helpers = {'KR_AMTEA_Arrivals','Sphere','Weierstrass','Rosenbrock',...
            'Ackley','Schwefel','Griewank','Rastrigin'};
    case 'APKACP_'
        helpers = {'KR_AMTEA_Arrivals','APKACP_Objective'};
    case 'CEC21_MTMO_CPLX'
        helpers = {'benchmark_CEC21_MTMO','getFun_CEC21_MTMO'};
    case 'CEC19_MTMO_CPLX'
        helpers = {'LZ09'};
    case 'MTMO_Instance'
        helpers = {'ZDT4_R','ZDT4_G'};
        if strcmp(className,'MTMO_Instance2')
            % The constrained instance evaluates RC/A and reads fronts from R/G.
            helpers = [helpers, {'ZDT4_RC','ZDT4_A'}];
        end
    case 'CMOMT'
        helpers = {'getFun_CMOMT'};
    case 'ATF'
        helpers = {'ATF_Func'};
    case 'MOSCP'
        helpers = {'sensorHVPoint','evaluateSensorCoverage'};
    case 'SCP'
        helpers = {'evaluateSensorCoverage'};
    case 'OPF_MTSO'
        helpers = {'Case_IEEE_30','Case_IEEE_57','IEEE_30_SO','IEEE_57_SO'};
    case 'OPF_MTMO'
        helpers = {'Case_IEEE_30','Case_IEEE_57','IEEE_30_MO','IEEE_57_MO'};
    case 'OPF_CMTMO'
        helpers = {'Case_IEEE_30','IEEE_30_Thermal','IEEE_30_WindSolar'};
    case {'CEC06_CSO','CEC10_CSO','CEC17_CSO','CEC17_SO','CEC22_SO','CEC20_RWCO'}
        helpers = {'assignBenchmarkTasks', ['benchmark_' suite]};
        if ismember(suite,{'CEC06_CSO','CEC10_CSO','CEC17_CSO','CEC20_RWCO'})
            helpers{end+1} = [suite '_Func'];
        end
        if ismember(suite,{'CEC10_CSO','CEC17_CSO','CEC17_SO','CEC22_SO'})
            helpers{end+1} = 'setDimensionParameters';
        end
        switch suite
            case 'CEC10_CSO'
                helpers{end+1} = 'cec10ConstrainedDimension';
            case 'CEC22_SO'
                helpers{end+1} = 'cec22DimensionSettings';
            case 'CEC20_RWCO'
                helpers{end+1} = 'eva_CEC20_RWCO';
        end
    case {'CEC19_MaTSO','CEC19_MaTMO','WCCI20_MaTSO','WCCI20_MaTMO'}
        helpers = {'setTaskCountParameters','resetManyTaskBenchmark',['benchmark_' suite]};
        if ismember(suite,{'CEC19_MaTMO','WCCI20_MaTMO'})
            helpers = [helpers, {['readData_' suite],['getFun_' suite]}];
        end
    case {'STOP','LSMaTSO'}
        helpers = {'setTaskCountParameters',['benchmark_' suite]};
    case {'WCCI20_MTSO','WCCI20_MTSO_EV','C4TOP'}
        helpers = {'assignBenchmarkTasks',['benchmark_' suite]};
    case {'C2TOP_Case1_P','C2TOP_Case2_P','C2TOP_Case3_P','C2TOP_Case4_P'}
        helpers = {'assignBenchmarkTasks','benchmark_CEC17_MTSO_Competitive'};
    case {'CCPLX_Case1_P','CCPLX_Case2_P'}
        helpers = {'assignBenchmarkTasks','benchmark_Comp_CPLX'};
    otherwise
        if ~isempty(regexp(className,'^CEC17_MTSO[1-9]_[CPN]I_[HML]S$','once'))
            helpers = {'assignBenchmarkTasks','benchmark_CEC17_MTSO'};
        elseif ~isempty(regexp(className,'^CEC17_MTMO[1-9]_[CPN]I_[HML]S$','once'))
            helpers = {'getFun_CEC17_MTMO'};
        elseif ismember(className,{'Func_Ackley','Func_Elliptic','Func_Griewank',...
                'Func_Rastrigin','Func_Rosenbrock','Func_Schwefel','Func_Schwefel2',...
                'Func_Sphere','Func_Weierstrass'})
            helpers = {'setDimensionParameters',className(6:end)};
        end
end
native = BenchmarkMexInfo(className);
if ~isempty(native)
    helpers = [helpers, {native.Name,'EvaluateBenchmarkMex','BenchmarkMexInfo'}];
end
% These suites bind different named evaluators for different instances.
% Read the simple @(x)name(...) wrappers without calling any objectives.
if ismember(suite,{'CEC19_MaTSO','WCCI20_MaTSO','STOP','LSMaTSO','C4TOP','CMT','CEC19_MTMO_CPLX',...
        'C2TOP_Case1_P','C2TOP_Case2_P','C2TOP_Case3_P','C2TOP_Case4_P'}) || ...
        ismember('benchmark_CEC17_MTSO',helpers)
    evaluators = cell(1,numel(problem.Fnc));
    for t = 1:numel(problem.Fnc)
        if ~isa(problem.Fnc{t},'function_handle'), continue; end
        token = regexp(func2str(problem.Fnc{t}),'^@\(\w+\)\s*(\w+)\(','tokens','once');
        if isempty(token) || ~isvarname(token{1}), continue; end
        name = token{1};
        if strcmp(suite,'LSMaTSO')
            name = regexprep(name,'_(G[23]?|N|S)$','');
        end
        evaluators{t} = name;
    end
    evaluators = evaluators(~cellfun('isempty',evaluators));
    if ~isempty(evaluators), helpers = [helpers, unique(evaluators,'stable')]; end
end
end
