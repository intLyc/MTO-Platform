function values = EvaluateBenchmarkMex(fnc, x, index, varargin)
%EVALUATEBENCHMARKMEX Support current and legacy CEC binaries from any folder.
persistent cache
if isempty(cache), cache = struct(); end
name = func2str(fnc);
if ~isfield(cache,name) || ~isequal(cache.(name).Function,fnc)
    info = BenchmarkMexInfo(name);
    if ~isempty(info.Error), error('MToP:BenchmarkMex','%s',info.Error); end
    info.Function = fnc;
    cache.(name) = info;
end
info = cache.(name);
if info.LegacyPaths
    % Old binaries continue reading even after fopen fails. Check each input
    % before entering native code and scope any folder change to this call.
    checkInputs(info,size(x,1),index,varargin{:});
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    previous = pwd;
    if ~strcmp(previous,root)
        cleanup = onCleanup(@() cd(previous));
        cd(root);
    end
end
values = fnc(x,index,varargin{:});
end

function checkInputs(info,dim,index,varargin)
shuffle = sprintf('shuffle_data_%d_D%d.txt',index,dim);
if strcmp(info.Name,'cec14_func')
    folder = sprintf('benchmark_%d',varargin{1});
    files = {fullfile(folder,sprintf('matrix_%d',varargin{2})), ...
        fullfile(folder,sprintf('bias_%d',varargin{2}))};
    if ismember(index,[17:22,29,30]), files{end+1} = fullfile('shuffle',shuffle); end
else
    files = {sprintf('M_%d_D%d.txt',index,dim),sprintf('shift_data_%d.txt',index)};
    if (strcmp(info.Name,'cec17_func') && ismember(index,[11:20,29,30])) || ...
            (strcmp(info.Name,'cec22_test_func') && ismember(index,6:8))
        files{end+1} = shuffle;
    end
end
for k = 1:numel(files)
    file = fullfile(info.Data,files{k});
    fid = fopen(file,'r');
    if fid < 0, error('MToP:BenchmarkData','Cannot read %s.',file); end
    fclose(fid);
end
end
