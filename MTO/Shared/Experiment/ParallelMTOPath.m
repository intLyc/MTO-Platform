function cleanup = ParallelMTOPath()
%PARALLELMTOPATH Make a shared installation visible before sending objects.
% Process workers can start with a different search path from the client.
% Keep their settings independent and restore them when the job ends.
cleanup = [];
if isempty(which('gcp')), return; end
pool = gcp();
if isempty(pool) || isa(pool,'parallel.ThreadPool'), return; end
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
% Each worker saves its own path. parfevalOnAll also works on pools that
% disable SPMD, including the process pools used for parfor-only jobs.
platformPath = genpath(root);
previous = parallel.pool.Constant(@() prepareWorker(root,platformPath));
task = parfevalOnAll(pool,@(saved) ~isempty(saved.Value),1,previous);
if any(fetchOutputs(task))
    cleanup = onCleanup(@() restoreWorkers(pool,previous));
end
end

function previous = prepareWorker(root,platformPath)
previous = '';
% A long-lived pool may have only the folders present before an upgrade.
if isfolder(root) && ~startsWith(path,platformPath)
    previous = path;
    addpath(platformPath,'-begin');
end
end

function restoreWorkers(pool,previous)
if ~isvalid(pool) || ~isequal(pool,gcp('nocreate')), return; end
task = parfevalOnAll(pool,@restoreWorker,0,previous);
fetchOutputs(task);
end

function restoreWorker(previous)
if ~isempty(previous.Value), path(previous.Value); end
end
