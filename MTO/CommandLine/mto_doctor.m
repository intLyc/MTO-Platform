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
names = {};
for folder = strsplit(genpath(root),pathsep)
    if isempty(folder{1}), continue; end
    files = dir(fullfile(folder{1},'*.m'));
    names = [names,{files.name}]; %#ok<AGROW>
end
[uniqueNames,~,index] = unique(names);
duplicates = uniqueNames(accumarray(index(:),1)>1);
duplicates = setdiff(duplicates,{'Contents.m'});
% Include common entry points and externally shadowed catalog classes.
check = {'mto','MTO_CMD','Problem','Algorithm','ReadMetricResult','CEDA_trans'};
for kind = {'Algorithms','Problems','Metrics'}
    items = mto_list(kind{1});
    check = [check,{items.Name}]; %#ok<AGROW>
end
report.Conflicts = struct('Name',{},'Active',{},'Files',{},'Identical',{});
for key = unique([check,erase(duplicates,'.m')])
    name = key{1};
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
