function [decFileName, normFileName] = HandlePolicySearchResult(Algo, Prob, targetDir)
% Export the final Gym or Brax policy pair from the live run objects.
% Use the same problem and algorithm immediately after run or parRun.

decFileName = '';
normFileName = '';
isPolicyProblem = contains(class(Prob), 'MaT_Gym') || ...
    contains(class(Prob), 'MaT_Brax');
if ~isPolicyProblem
    return;
end

for t = 1:Prob.T
    fprintf('%s, %.2f%%, %s, %s T%d: %.4g\n', ...
        datestr(now, 'mm-dd HH:MM:SS'), 100 * Algo.FE / Prob.maxFE, ...
        Algo.Name, Prob.Name, t, -Algo.Best{t}.Obj);
end
if Algo.FE < Prob.maxFE
    return;
end

timestamp = datestr(now, 'yyyymmdd_HHMMSS');
Dec = nan(Prob.T, max(Prob.D));
for t = 1:Prob.T
    realDec = Algo.Best{t}.Dec(1:Prob.D(t)) .* ...
        (Prob.Ub{t} - Prob.Lb{t}) + Prob.Lb{t};
    Dec(t, 1:Prob.D(t)) = realDec;
end

normalizer = cell(1, Prob.T);
for t = 1:Prob.T
    if contains(class(Prob), 'MaT_Gym')
        envName = char(Prob.tasks(t).name);
    else
        envName = Prob.envNames{t};
    end
    if isprop(Prob, 'PolicyNormalizer') && ~isempty(Prob.PolicyNormalizer{t})
        normalizer{t} = Prob.PolicyNormalizer{t};
    else
        % Support older problem classes without per-batch snapshots.
        normalizer{t}.mean = double(Prob.ObsMean{t});
        normalizer{t}.std = double(Prob.ObsStd{t});
    end
    normalizer{t}.name = envName;
    normalizer{t}.hiddenLayers = double(Prob.hiddenLayers);
    normalizer{t}.hiddenSize = double(Prob.hiddenSize);
end

algoNameSafe = regexprep(Algo.Name, '[^a-zA-Z0-9_.-]', '_');
if nargin < 3 || isempty(targetDir)
    baseDir = fileparts(which(class(Prob)));
    targetDir = fullfile(baseDir, 'Data', algoNameSafe);
end
if ~exist(targetDir, 'dir')
    mkdir(targetDir);
end

% Preserve the reader's timestamp suffix for repeated exports in one second.
prefix = algoNameSafe;
index = 1;
while true
    decFileName = fullfile(targetDir, [prefix '_Dec_' timestamp '.mat']);
    normFileName = fullfile(targetDir, [prefix '_Normalizer_' timestamp '.mat']);
    if ~isfile(decFileName) && ~isfile(normFileName)
        break;
    end
    index = index + 1;
    prefix = sprintf('%s_%d', algoNameSafe, index);
end
save(decFileName, 'Dec');
save(normFileName, 'normalizer');
fprintf('Results saved:\n  [Dec]  %s\n  [Norm] %s\n', ...
    decFileName, normFileName);
end
