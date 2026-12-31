function report = mto_doctor()
%MTO_DOCTOR Inspect the active platform, dependencies and path collisions.
%   No files or path preferences are changed. Duplicate files are reported
%   with their active resolution so users can reproduce an earlier session.
session = mto_session(); %#ok<NASGU>
root = fileparts(fileparts(mfilename('fullpath')));
report.Version = mto_version();
report.Release = version('-release');
report.Platform = computer;
report.Root = root;
report.Statistics = ~isempty(ver('stats'));
report.Parallel = ~isempty(ver('parallel'));
report.Warnings = {};
if ~report.Statistics
    report.Warnings{end+1} = 'Statistics and Machine Learning Toolbox is missing.';
end
report.Mex = BenchmarkMexInfo();
for entry = report.Mex
    if ~isempty(entry.Error), report.Warnings{end+1} = entry.Error; end
end
% A host application may shadow a public operator even when the platform
% contains a single copy. genpath excludes private implementations.
folders = strsplit(genpath(root),pathsep);
names = repmat({{}},size(folders));
for k = 1:numel(folders)
    if isempty(folders{k}), continue; end
    files = dir(fullfile(folders{k},'*.m'));
    names{k} = {files(~[files.isdir]).name};
end
check = setdiff([names{:}],{'Contents.m'});
report.Conflicts = struct('Name',{},'Active',{},'Files',{},'Identical',{});
for k = 1:numel(check)
    [~,name] = fileparts(check{k});
    if ~isvarname(name), continue; end
    found = which(name,'-all');
    if numel(found) < 2, continue; end
    hashes = cellfun(@MToPFileDigest,found,'UniformOutput',false);
    same = ~isempty(hashes{1}) && all(strcmp(hashes{1},hashes));
    report.Conflicts(end+1) = struct('Name',name,'Active',which(name),'Files',{found},'Identical',same);
    if ~same
        report.Warnings{end+1} = sprintf('%s has different implementations. Active file: %s',name,which(name));
    end
end
end
