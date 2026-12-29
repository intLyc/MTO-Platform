function info = BenchmarkMexInfo(target)
%BENCHMARKMEXINFO Locate the native dependency of a catalog problem or MEX.
% No argument returns all bundled C++ benchmarks without executing them.
if nargin == 0
    info = [BenchmarkMexInfo('cec14_func'), BenchmarkMexInfo('cec17_func'), ...
        BenchmarkMexInfo('cec22_test_func')];
    return;
end
root = fileparts(fileparts(mfilename('fullpath')));
if strcmp(target,'cec14_func') || startsWith(target,{'WCCI20_MTSO','CCPLX_Case'})
    name = 'cec14_func';
    folder = fullfile(root,'Multi-task','WCCI20-MTSO');
    data = 'Tasks';
elseif strcmp(target,'cec17_func') || startsWith(target,'CEC17_SO') || strcmp(target,'MaT_CEC17_SO')
    name = 'cec17_func';
    folder = fullfile(root,'Single-task','CEC17-SO');
    data = 'input_data';
elseif strcmp(target,'cec22_test_func') || startsWith(target,'CEC22_SO')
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
