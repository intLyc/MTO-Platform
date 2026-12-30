function cleanup = mto_session(mode)
% Temporarily enable MToP for callers with only CommandLine on their path.
% Restore the host application even when its objective or a solver fails.
persistent readyPath
previous = path;
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if nargin && strcmp(mode,'path')
    % Direct analysis owns its RNG (e.g. Monte Carlo HV). A nested call
    % on an initialized path needs no additional session or cleanup.
    if strcmp(readyPath,previous) || strcmp(which('ReadPlatformCatalog'), ...
            fullfile(root,'Shared','Catalog','ReadPlatformCatalog.m'))
        cleanup = [];
        return;
    end
    cleanup = onCleanup(@() path(previous));
else
    folder = pwd;
    state = rng;
    cleanup = onCleanup(@() restore(previous,folder,state));
end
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
