function info = ValidateMTOData(data)
%VALIDATEMTODATA Check the shared experiment layout without altering results.
%   Optional diagnostics describe recorded lengths, including older files
%   where decisions were sampled independently from objectives and CV.
required = {'Reps', 'Problems', 'Algorithms', 'Results', 'RunTimes'};
if ~isstruct(data) || ~isscalar(data) || ~all(isfield(data, required))
    error('MToP:InvalidData', 'MTOData must contain Reps, Problems, Algorithms, Results, and RunTimes.');
end
validateattributes(data.Reps, {'numeric'}, {'scalar', 'integer', 'positive', 'finite'});
shape = [numel(data.Problems), numel(data.Algorithms), double(data.Reps)];
if any(shape == 0) || ~isstruct(data.Problems) || ~isfield(data.Problems, 'T') || ...
        ~isstruct(data.Algorithms) || ...
        ~isstruct(data.Results) || ~all(isfield(data.Results, {'Obj', 'CV'})) || ...
        ~isequal([size(data.Results, 1), size(data.Results, 2), size(data.Results, 3)], shape) || ...
        ~isequal([size(data.RunTimes, 1), size(data.RunTimes, 2), size(data.RunTimes, 3)], shape) || ...
        ndims(data.Results) > 3 || ndims(data.RunTimes) > 3
    error('MToP:InvalidDataShape', 'Results and RunTimes must match Problems x Algorithms x Reps.');
end
hasDec = isfield(data.Results, 'Dec');
if nargout
    info.HistoryLengths = zeros(shape);
    info.DecisionLengths = zeros(shape);
    info.FinalObjectiveOnly = false(shape);
end
for i = 1:numel(data.Results)
    prob = mod(i - 1, shape(1)) + 1;
    record = data.Results(i);
    tasks = data.Problems(prob).T;
    count = size(record.CV, 2);
    if ~isscalar(tasks) || isempty(record.CV) || size(record.CV, 1) ~= tasks
        error('MToP:InvalidHistory', 'Result %d has an empty history or an incorrect task count.', i);
    end
    if iscell(record.Obj)
        lengths = cellfun(@(value) size(value, 1), record.Obj(:));
        aligned = numel(record.Obj) == tasks && all(lengths == count);
        % Some older multi-objective archives contain just the final
        % population alongside a complete CV history for every task.
        if ~aligned && count > 1 && numel(record.Obj) == tasks && all(lengths == 1) && ...
                all(cellfun(@(v) size(v, 2) == size(record.CV, 3), record.Obj(:)))
            aligned = true;
            if nargout, info.FinalObjectiveOnly(i) = true; end
        end
    else
        aligned = size(record.Obj, 1) == tasks && size(record.Obj, 2) == count;
    end
    if ~aligned
        error('MToP:InvalidHistory', 'Result %d has inconsistent Obj and CV history dimensions.', i);
    end
    % Older GUI releases reduced or padded Obj/CV without resampling Dec.
    % Only the task axis is shared in that case. Never guess the mapping.
    if hasDec && ~isempty(record.Dec)
        if size(record.Dec, 1) ~= tasks
            error('MToP:InvalidHistory', 'Result %d has an incorrect Dec task count.', i);
        end
        if nargout, info.DecisionLengths(i) = size(record.Dec, 2); end
    end
    if nargout, info.HistoryLengths(i) = count; end
end
if nargout
    info.VariableReps = any(info.HistoryLengths ~= info.HistoryLengths(:, :, 1), 3);
    independent = info.DecisionLengths ~= info.HistoryLengths;
    % After reduction the two lengths can coincide by chance.
    if isfield(data, 'Meta') && isstruct(data.Meta) && isscalar(data.Meta) && ...
            isfield(data.Meta, 'UnalignedDec') && islogical(data.Meta.UnalignedDec) && ...
            isequal(size(data.Meta.UnalignedDec), size(data.Results))
        independent = independent | data.Meta.UnalignedDec;
    end
    info.UnalignedDec = info.DecisionLengths > 0 & independent;
end
end
