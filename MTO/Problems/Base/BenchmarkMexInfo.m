function info = BenchmarkMexInfo(target)
%BENCHMARKMEXINFO Locate a bundled native benchmark by MEX name.
% Runs and metadata use the actual task declarations in Problem.RequiredMex.
% The class-name aliases below serve only callers of the older lookup API.
% No argument returns all bundled C++ benchmarks without executing them.
if nargin == 0
    names = {'cec14_func','cec17_func','cec22_test_func'};
elseif isa(target,'Problem')
    names = reshape(target.RequiredMex,1,[]);
else
    info = bundled(target);
    if isempty(info), info = legacyLookup(target); end
    return;
end
info = [];
for i = 1:numel(names)
    entry = bundled(names{i});
    if isempty(entry)
        % A custom problem can supply its own MEX on the MATLAB path.
        if ~isvarname(names{i}) || exist(names{i},'file') ~= 3
            error('MToP:BenchmarkMex','No compiled MEX on the current path for %s.',names{i});
        end
        continue;
    end
    info = [info,entry]; %#ok<AGROW>
end
end

function info = bundled(target)
root = fileparts(fileparts(mfilename('fullpath')));
if strcmp(target,'cec14_func')
    name = 'cec14_func';
    folder = fullfile(root,'Multi-task','WCCI20-MTSO');
    data = 'Tasks';
elseif strcmp(target,'cec17_func')
    name = 'cec17_func';
    folder = fullfile(root,'Single-task','CEC17-SO');
    data = 'input_data';
elseif strcmp(target,'cec22_test_func')
    name = 'cec22_test_func';
    folder = fullfile(root,'Single-task','CEC22-SO');
    data = 'Data';
else
    info = [];
    return;
end
info.Name = name;
info.Source = fullfile(folder,[name '.cpp']);
info.Binary = fullfile(folder,[name '.' mexext]);
info.Data = fullfile(folder,data);
info.LegacyPaths = false;
info.Error = '';
if ~isfile(info.Binary)
    info.Error = sprintf('Missing %s. Run mto_build_mex(''%s'') with a C++ compiler.',info.Binary,name);
elseif ~strcmp(which(name),info.Binary)
    info.Error = sprintf('Expected %s but MATLAB resolves %s to %s.',info.Binary,name,which(name));
elseif ~isfolder(info.Data)
    info.Error = sprintf('Missing benchmark data directory %s.',info.Data);
else
    % The shipped legacy binaries embed the literal prefix "./Problems/".
    % Inspect it without invoking old native code in the wrong directory.
    fid = fopen(info.Binary,'rb');
    if fid < 0
        info.Error = sprintf('Cannot read %s.',info.Binary);
        return;
    end
    cleanup = onCleanup(@() fclose(fid));
    info.LegacyPaths = contains(char(fread(fid,Inf,'*uint8').'),'./Problems/');
end
end

function info = legacyLookup(target)
% Only the historical helper API accepts a catalog class instead of a MEX.
if startsWith(target,{'WCCI20_MTSO','CCPLX_Case'})
    info = bundled('cec14_func');
elseif startsWith(target,'CEC17_SO') || strcmp(target,'MaT_CEC17_SO')
    info = bundled('cec17_func');
elseif startsWith(target,'CEC22_SO')
    info = bundled('cec22_test_func');
else
    info = [];
end
end
