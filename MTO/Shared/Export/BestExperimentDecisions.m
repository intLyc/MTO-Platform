function [decisions,missing] = BestExperimentDecisions(data, scores, minimize)
%BESTEXPERIMENTDECISIONS Export each row's best recorded algorithm and run.
% Rows without a finite score keep empty cells at their original positions.
if ~isfield(data.Results,'Dec') || any(cellfun(@isempty,{data.Results.Dec}))
    error('MToP:MissingDecisions', ...
        'Some runs have no saved decisions. Split the data to export recorded runs.');
end
rows = size(scores,1);
perProblem = rows == numel(data.Problems);
if isempty(scores) || (~perProblem && rows ~= sum([data.Problems.T])) || ...
        size(scores,2) ~= numel(data.Algorithms) || size(scores,3) ~= data.Reps
    error('MToP:MissingRunScores','Select a metric with a score for each repetition.');
end

% Keep MATLAB's first-match order across algorithms, then repetitions.
values = reshape(scores,rows,[]);
valid = any(isfinite(values),2);
missing = find(~valid);
if ~any(valid)
    error('MToP:NoValidScores','No task has a finite score. No decisions can be exported.');
end
values(~isfinite(values)) = NaN;
if minimize
    [~,best] = min(values,[],2,'omitnan');
else
    [~,best] = max(values,[],2,'omitnan');
end
[algorithms,reps] = ind2sub([size(scores,2),size(scores,3)],best);
history = ReadRunMetadata(data);
hasSizes = isfield(history,'FinalPopulationSize');
decisions = cell(numel(data.Problems),max([data.Problems.T]));
offset = 0;
for p = 1:numel(data.Problems)
    problem = data.Problems(p);
    for t = 1:problem.T
        row = offset + t;
        if perProblem, row = p; end
        if ~valid(row), continue; end
        a = algorithms(row);
        r = reps(row);
        dec = data.Results(p,a,r).Dec;
        d = problem.D(t);
        if max(problem.M) == 1
            decisions{p,t} = reshape(dec(t,end,1:d),1,d);
        else
            population = reshape(dec(t,end,:,1:d),[],d);
            % Older files have no population lengths. Keep every row there.
            if hasSizes
                sizes = history(p,a,r).FinalPopulationSize;
                if isnumeric(sizes) && isreal(sizes) && numel(sizes) == problem.T && ...
                        sizes(t) >= 1 && sizes(t) < size(dec,3) && sizes(t) == fix(sizes(t))
                    population = population(1:sizes(t),:);
                end
            end
            decisions{p,t} = population;
        end
    end
    offset = offset + problem.T;
end
end
