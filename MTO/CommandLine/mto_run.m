function [data, plan] = mto_run(algorithms, problems, varargin)
%MTO_RUN Run catalog entries, configured structures or MATLAB objects in memory.
%   P = struct('Name','CMT1','N',16,'maxFE',384);
%   D = mto_run({'MFEA','MFDE'},P,'Reps',3,'GlobalSeed',2333);
%   Options include Reps, Parallel, ResultsNum, SaveDec, GlobalSeed, SaveMeta,
%   SaveName, Overwrite and Verbose. Saving is opt-in. See also mto_validate.
%   Par_Flag, Results_Num, Save_Dec, Global_Seed, Save_Meta and Save_Name
%   remain accepted and are the keys returned in plan.Options. Specify each
%   setting using only one spelling.
%   plan.Warnings includes distinct warnings reported by solvers. For
%   multi-objective runs, plan.Reference contains the full task references.
session = mto_session(); %#ok<NASGU>
[plan, algorithms, problems] = mto_plan(algorithms, problems, varargin{:});
opt = plan.Options;
seeds = opt.Global_Seed + (0:opt.Reps-1);
[data, refs, warnings] = RunMTOExperiment(algorithms, problems, opt.Reps, opt.Par_Flag, ...
    opt.Results_Num, opt.Save_Dec, seeds, opt.Save_Meta, opt.Verbose);
if ~isempty(warnings), plan.Warnings = unique([plan.Warnings,warnings],'stable'); end
% A 1.x Optimum cell cannot encode both a front and an independent HV point.
if nargout > 1 && ~isempty(refs), plan.Reference = refs; end
if ~isempty(opt.Save_Name)
    plan.Options.Save_Name = mto_save(data,opt.Save_Name,'Overwrite',opt.Overwrite);
else
    ValidateMTOData(data);
end
end
