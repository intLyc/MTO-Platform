function out = ConvertExperimentResult(tmp, multiObjective, commandLine)
% Convert task-by-generation records while retaining each runner's field
% order and its original orientation of multi-objective task cells.
if nargin < 3, commandLine = false; end
saveDec = isfield(tmp, 'Dec');
if saveDec && commandLine
    out = struct('Obj', [], 'Dec', [], 'CV', []);
else
    out = struct('Obj', [], 'CV', []);
    if saveDec, out.Dec = []; end
end
if isempty(tmp)
    if multiObjective && ~commandLine, out.Obj = cell(1, size(tmp, 1)); end
    return;
end

% Reserve the full history using the first record's indexed assignment.
% This preserves MATLAB's type and singleton-dimension rules for each field.
nTasks = size(tmp, 1);
nGen = size(tmp, 2);
if multiObjective
    if commandLine
        out.Obj = cell(nTasks, 1);
    else
        out.Obj = cell(1, nTasks);
    end
    if saveDec, out.Dec(nTasks, nGen, :, :) = tmp(1).Dec; end
else
    out.Obj(nTasks, nGen, :) = tmp(1).Obj;
    if saveDec, out.Dec(nTasks, nGen, :) = tmp(1).Dec; end
end
out.CV(nTasks, nGen, :) = tmp(1).CV;
for t = 1:nTasks
    if multiObjective
        % The number of objectives can differ between tasks.
        out.Obj{t}(nGen, :, :) = tmp(t, 1).Obj;
    end
    for g = 1:nGen
        if multiObjective
            out.Obj{t}(g, :, :) = tmp(t, g).Obj;
            if saveDec
                out.Dec(t, g, :, :) = tmp(t, g).Dec;
            end
        else
            out.Obj(t, g, :) = tmp(t, g).Obj;
            if saveDec
                out.Dec(t, g, :) = tmp(t, g).Dec;
            end
        end
        out.CV(t, g, :) = tmp(t, g).CV;
    end
end
end
