function MTOData = mto(varargin)
%% MTO Platform (MToP)
% GUI: directly run 'mto'
% Command-line setup: mto_setup (see also mto_list, mto_metric, mto_report)
% In-memory experiments: mto_run, mto_solve. JSON interface: mto_agent.
% Inspect or verify a saved experiment: mto_inspect, mto_replay.
% Command-Line Examples:
%   mto({MFEA, MFDE}, {CMT1, CMT2})
%   mto({MFEA, MFDE}, {CMT1, CMT2}, 5, true, 100, false, 'MTOData.mat', 2333)
%   mto({MFEA, MFDE}, {CMT1, CMT2}, 'Reps', 5, 'Par_Flag', true)
% Input:
%   AlgoCell: Cell array of algorithm objects or names
%   ProbCell: Cell array of problem objects or names
%   'Reps' (optional): Number of independent runs (default: 1)
%   'Par_Flag' (optional): true/false for parallel calculation (default: false)
%   'Results_Num' (optional): Number of results to save (default: 50)
%   'Save_Dec' (optional): true/false for saving decision variables (default: false)
%   'Save_Name' (optional): Name of the saved .mat file (default: 'MTOData.mat')
%   'Save_Meta' (name-value only): record run settings and seeds (default: false)
%   'Global_Seed' (optional): Seed for random number generator (default: random)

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
