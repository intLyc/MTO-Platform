function MTOData = mto(varargin)
%% MTO Platform (MToP)
% GUI: directly run 'mto'
% Command-line setup: mto_setup (see also mto_list, mto_metric, mto_report)
% In-memory experiments: mto_run, mto_solve. JSON interface: mto_agent.
% Inspect or verify a saved experiment: mto_inspect, mto_replay.
% Command-Line Examples:
%   mto({MFEA, MFDE}, {CMT1, CMT2})
%   mto({MFEA, MFDE}, {CMT1, CMT2}, 5, true, 100, false, 'MTOData.mat', 2333)
%   mto({MFEA, MFDE}, {CMT1, CMT2}, 'Reps', 5, 'Parallel', true)
% Input:
%   AlgoCell: Cell array of algorithm objects or names
%   ProbCell: Cell array of problem objects or names
%   'Reps' (optional): Number of independent runs (default: 1)
%   'Parallel' or 'Par_Flag' enables parallel calculation (default false).
%   'ResultsNum' or 'Results_Num' sets the result count (default 50).
%   'SaveDec' or 'Save_Dec' stores decision variables (default false).
%   'SaveName' or 'Save_Name' sets the MAT file (default 'MTOData.mat').
%   Both input forms record settings and seeds by default.
%   Use 'SaveMeta',false or 'Save_Meta',false to omit metadata.
%   'GlobalSeed' or 'Global_Seed' sets the random seed (default random).

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

cd(fileparts(mfilename('fullpath')));
% Keep detecting new folders and preserve the original path precedence.
mto_setup();

if nargin == 0
    % run with GUI
    MTO_GUI();
elseif nargin >= 2
    % run with command line, return data
    MTOData = MTO_CMD(varargin{:});
else
    error('Invalid number of input arguments.');
end

end
