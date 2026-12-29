function [data, plan] = mto_run(algorithms, problems, varargin)
%MTO_RUN Run catalog entries, configured structures or MATLAB objects in memory.
%   P = struct('Name','CMT1','N',16,'maxFE',384);
%   D = mto_run({'MFEA','MFDE'},P,'Reps',3,'Global_Seed',2333);
%   Options: Reps, Par_Flag, Results_Num, Save_Dec, Global_Seed, Save_Meta,
%   Save_Name, Overwrite and Verbose. Saving is opt-in. See also mto_validate.
session = mto_session(); %#ok<NASGU>
[plan, algorithms, problems] = mto_plan(algorithms, problems, varargin{:});
opt = plan.Options;
seeds = opt.Global_Seed + (0:opt.Reps-1);
data = RunMTOExperiment(algorithms, problems, opt.Reps, opt.Par_Flag, ...
    opt.Results_Num, opt.Save_Dec, seeds, opt.Save_Meta, opt.Verbose);
if ~isempty(opt.Save_Name)
    plan.Options.Save_Name = mto_save(data,opt.Save_Name,'Overwrite',opt.Overwrite);
else
    ValidateMTOData(data);
end
end
