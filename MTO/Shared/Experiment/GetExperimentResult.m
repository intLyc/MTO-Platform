function [result, history] = GetExperimentResult(algorithm, problem)
%GETEXPERIMENTRESULT Keep the original getResult contract for custom solvers.
result = algorithm.getResult(problem);
if nargout < 2, return; end
history = struct('CheckpointIndices', [], 'CheckpointFE', [], ...
    'TaskCheckpointFE', [], 'StopFE', [], 'FinalPopulationSize', []);
% Legacy MTO_CMD solvers need not derive from Algorithm or expose FE.
if isstruct(algorithm)
    if isfield(algorithm,'FE'), history.StopFE = algorithm.FE; end
    return;
end
mc = metaclass(algorithm);
if ~isa(algorithm,'Algorithm')
    counter = mc.PropertyList(strcmp({mc.PropertyList.Name},'FE'));
    if ~isscalar(counter) || ~isequal(counter.GetAccess,'public'), return; end
end
history.StopFE = algorithm.FE;
% An override may use its own sampling scheme. Never infer its FE from length.
method = mc.MethodList(strcmp({mc.MethodList.Name}, 'getResult'));
if ~isscalar(method) || isempty(result), return; end
count = size(result, 2);
switch method.DefiningClass.Name
    case 'Algorithm'
        slots = find(algorithm.Result_Buffer_FE > 0);
        if isempty(algorithm.Result_Buffer) || isempty(slots)
            generations = size(algorithm.Result, 2);
            [~, ids] = SampleResultByFE(1:generations, algorithm.FE_Gen, count);
            history.CheckpointFE = algorithm.FE_Gen(ids);
        else
            ids = BufferedResultIndices(count, slots);
            history.CheckpointFE = algorithm.Result_Buffer_FE(ids);
            if max(problem.M) > 1
                history.FinalPopulationSize = [algorithm.Result_Buffer(:,ids(end)).PopSize];
            end
        end
        history.CheckpointIndices = ids;
    case 'StreamAlgorithm'
        % Each task is sampled on its own local clock.
        history.TaskCheckpointFE = nan(problem.T, count);
        history.CheckpointIndices = nan(problem.T, count);
        for t = 1:problem.T
            records = algorithm.TaskHistory{t};
            if isempty(records), continue; end
            fe = [records.FE];
            [history.TaskCheckpointFE(t,:), ids] = SampleResultByFE(fe, fe, count);
            % Compact histories have fewer rows than original evaluations.
            if ~isempty(algorithm.TaskBatchIndices)
                ids = algorithm.TaskBatchIndices{t}(ids);
            end
            history.CheckpointIndices(t,:) = ids;
        end
end
end
