function schema = mto_actions()
% Single list shared by discovery and strict top-level validation.
run = {'Reps','Global_Seed','Results_Num','Par_Flag','Save_Dec','OutputDir'};
metrics = {'Metrics','Reference','Parallel','UseCache','ForceRecompute','Global_Seed','OutputDir'};
schema.describe = action({}, {}, 'Describe the JSON interface.');
schema.list = action({'Kind'}, {'Task','Objective','Year','Constrained','Competitive','Stream'}, 'List Algorithms, Problems or Metrics.');
schema.info = action({'Name'}, {'Kind'}, 'Inspect one catalog entry and parameter keys.');
schema.doctor = action({}, {}, 'Report dependencies and path conflicts.');
schema.validate = action({'Algorithms','Problems'}, [run,{'Metrics','Reference'}], 'Check a run, optional metrics and budget without starting an optimizer or writing experiment results.');
schema.run = action({'Algorithms','Problems'}, run, 'Run an experiment and save MTOData.mat.');
schema.solve = action({'Algorithm','Application'}, {'Global_Seed','Results_Num','OutputDir'}, 'Solve a caller-registered application.');
schema.inspect = action({'Input'}, {}, 'Inspect a trusted MTOData file.');
schema.reference = action({'Input'}, {'Reference'}, 'Inspect a catalog problem or trusted MAT file. Reference accepts task settings or a JSON filename.');
schema.process = action({'Input','Operation','Argument'}, {'PreserveHistory','OutputDir'}, 'Split, Merge, Reduce or Precision on one or more files. Merge can preserve all checkpoints. Pass Result.Files to the next process action.');
schema.metric = action({'Input','Metrics'}, setdiff(metrics,{'Metrics'},'stable'), 'Calculate metric tables and save the dataset with enabled caches.');
schema.report = action({'Input'}, [metrics,{'Show','Format','Test','Base','Highlight','Formats','Plots','Mode','Split','FigureFormats'}], 'Generate GUI-style tables and plots.');
schema.replay = action({'Input'}, {'Problems','Algorithms','Reps','Tolerance'}, 'Compare a selection with a new run, without saving over the source.');
end

function description = action(required,optional,help)
aliases = mto_run_aliases(optional);
optional = [struct2cell(aliases).', optional];
description = struct('Required',{required},'Optional',{optional},'Description',help);
end
