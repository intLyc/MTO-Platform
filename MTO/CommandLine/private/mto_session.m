function cleanup = mto_session()
% Temporarily enable MToP for callers with only CommandLine on their path.
% Restore the host application even when its objective or a solver fails.
persistent readyPath
previous = path;
folder = pwd;
state = rng;
cleanup = onCleanup(@() restore(previous,folder,state));
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if ~strcmp(which('mto_setup'),fullfile(root,'mto_setup.m'))
    addpath(root,'-begin');
    if ~strcmp(which('mto_setup'),fullfile(root,'mto_setup.m'))
        error('MToP:SetupPath','A different mto_setup shadows the platform in %s.',root);
    end
end
if ~strcmp(readyPath,path)
    mto_setup();
    readyPath = path;
end
end

function restore(previous,folder,state)
if ~strcmp(folder,pwd), cd(folder); end
if ~strcmp(previous,path), path(previous); end
rng(state);
end
