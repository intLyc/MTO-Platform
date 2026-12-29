function files = mto_build_mex(name)
%MTO_BUILD_MEX Build missing native benchmarks for the active MATLAB platform.
%   mto_build_mex() skips existing binaries. To rebuild explicitly, call
%   mto_build_mex('cec14_func'), mto_build_mex('cec17_func'),
%   mto_build_mex('cec22_test_func') or mto_build_mex('all').
session = mto_session(); %#ok<NASGU>
suites = BenchmarkMexInfo();
if nargin == 0
    suites = suites(~arrayfun(@(entry)isfile(entry.Binary),suites));
else
    name = validatestring(name,[{suites.Name},{'all'}]);
    if ~strcmp(name,'all'), suites = suites(strcmp({suites.Name},name)); end
end
files = {suites.Binary};
if isempty(files), return; end
work = tempname;
mkdir(work);
cleanup = onCleanup(@() rmdir(work,'s'));
flags = {};
if ismac
    % These C++ sources use the C MEX entry point only.
    flags = {'LINKEXPORTCPP='};
end
for k = 1:numel(suites)
    entry = suites(k);
    mex(flags{:},'-outdir',work,entry.Source);
    clear(entry.Name);
    movefile(fullfile(work,[entry.Name '.' mexext]),entry.Binary,'f');
end
clear EvaluateBenchmarkMex
rehash;
end
