function result_table = IOHconvert(metric_result, data)
%% IOHconvert - Convert metric_result of MToP to IOHanalyzer csv format
% The original (metric_result, problems) form has no run lengths.
if isscalar(data) && isfield(data,'Problems')
    problems = data.Problems;
else
    problems = data;
end

% Extract basic information
num_algorithms = length(metric_result.ColumnName);
num_rows = length(metric_result.RowName);
num_reps = size(metric_result.ConvergeData.X, 3);

num_probs = length(problems);
if num_rows == num_probs % each problem metric
    DimVector = zeros(1, num_probs);
    for i = 1:num_probs
        DimVector(i) = round(mean(problems(i).D));
    end
else % each task metric
    DimVector = [problems.D];
end

% Get all data dimensions
[~, ~, ~, num_gens] = size(metric_result.ConvergeData.X);

% Vectorized processing
% Reshape data to 2D for easier processing
X_reshaped = reshape(metric_result.ConvergeData.X, [], num_gens);
Y_reshaped = reshape(metric_result.ConvergeData.Y, [], num_gens);

% Find all valid (non-NaN) entries
valid_mask = ~isnan(Y_reshaped);
% Curves are extended for plotting across runs. Keep every recorded point,
% including repeated FE, and skip only the tail beyond the run's own length.
if isscalar(data) && isfield(data,'Results') && isfield(data.Results,'CV') && ...
        isequal(size(data.Results,1:3),[num_probs num_algorithms num_reps])
    lengths = arrayfun(@(r) size(r.CV,2),data.Results);
    if num_rows ~= num_probs
        lengths = repelem(lengths,[problems.T],1,1);
    end
    if numel(lengths) == size(valid_mask,1)
        for i = find(lengths(:).' < num_gens)
            n = lengths(i);
            % Preserve independently sampled legacy grids. Relative scores
            % may change even where the last FE was repeated for display.
            if n > 0 && all(X_reshaped(i,n+1:end) == X_reshaped(i,n))
                valid_mask(i,n+1:end) = false;
            end
        end
    end
end

% Pre-allocate based on total valid entries
total_valid = sum(valid_mask(:));
fe_array = zeros(total_valid, 1);
val_array = zeros(total_valid, 1);
row_indices = zeros(total_valid, 1);
algo_indices = zeros(total_valid, 1);
rep_indices = zeros(total_valid, 1);

% Fill arrays using vectorized operations
idx = 1;
for i = 1:size(X_reshaped, 1)
    valid_cols = valid_mask(i, :);
    n_valid = sum(valid_cols);

    if n_valid > 0
        end_idx = idx + n_valid - 1;
        fe_array(idx:end_idx) = X_reshaped(i, valid_cols);
        val_array(idx:end_idx) = Y_reshaped(i, valid_cols);

        % Calculate original indices
        [row_idx, algo_idx, rep_idx] = ind2sub([num_rows, num_algorithms, num_reps], i);
        row_indices(idx:end_idx) = row_idx;
        algo_indices(idx:end_idx) = algo_idx;
        rep_indices(idx:end_idx) = rep_idx;

        idx = end_idx + 1;
    end
end

% Convert indices to names (ensure same length)
task_names = cell(total_valid, 1);
algo_names = cell(total_valid, 1);
dims = cell(total_valid, 1);

for k = 1:total_valid
    dims{k} = DimVector(row_indices(k));
    task_names{k} = metric_result.RowName{row_indices(k)};
    algo_names{k} = metric_result.ColumnName{algo_indices(k)};
end

% Create table
result_table = table(fe_array, val_array, task_names, algo_names, dims, rep_indices, ...
    'VariableNames', {'EvaluationCount', 'Values', 'FunctionID', 'AlgorithmID', 'Dim', 'RunID'});

end
