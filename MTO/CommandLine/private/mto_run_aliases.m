function aliases = mto_run_aliases(allowed)
%MTO_RUN_ALIASES Original option keys and their preferred spellings.
% Filter by action so analysis Parallel remains an analysis option.
aliases = struct('Par_Flag','Parallel', 'Results_Num','ResultsNum', ...
    'Save_Dec','SaveDec', 'Save_Meta','SaveMeta', ...
    'Save_Name','SaveName', 'Global_Seed','GlobalSeed');
if nargin
    aliases = rmfield(aliases, setdiff(fieldnames(aliases), allowed));
end
end
