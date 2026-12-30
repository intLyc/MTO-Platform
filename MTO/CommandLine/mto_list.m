function entries = mto_list(kind, varargin)
%MTO_LIST Discover algorithms, problems or metrics without constructing them.
%   mto_list('Algorithms') includes all task types, including streams.
%   mto_list('Algorithms','Task','Multi-task','Objective','Single-objective')
%   uses the GUI filters. Stream, Constrained and Competitive default to false
%   when filtering algorithms/problems. Year can also be used on its own.
%   mto_list('Metrics','Objective','Multi-objective') selects by labels.
session = mto_session('path'); %#ok<NASGU>
kind = validatestring(kind, {'Algorithms','Problems','Metrics'});
p = inputParser;
p.PartialMatching = false;
addParameter(p, 'Task', '');
addParameter(p, 'Objective', '');
addParameter(p, 'Year', []);
for key = {'Constrained','Competitive','Stream'}
    addParameter(p, key{1}, false, @(v) isscalar(v) && (islogical(v) || isnumeric(v) && ismember(v,[0 1])));
end
parse(p, varargin{:});
opt = p.Results;
tasks = {'Single-task','Multi-task','Many-task'};
objectives = {'Single-objective','Multi-objective','Many-objective'};
if strlength(opt.Task), tasks = validatestring(opt.Task, tasks); end
if strlength(opt.Objective), objectives = validatestring(opt.Objective, objectives); end
used = setdiff(fieldnames(opt), [p.UsingDefaults(:); {'Year'}]);
if strcmp(kind,'Metrics') || isempty(used)
    required = {tasks, objectives};
    if opt.Constrained, required{end+1} = 'Constrained'; end
    if opt.Competitive, required{end+1} = 'Competitive'; end
    if opt.Stream, required{end+1} = 'Stream'; end
    excluded = {};
else
    [required, excluded] = CatalogFilter(tasks, objectives, opt.Constrained, opt.Competitive, opt.Stream);
end
root = fileparts(fileparts(mfilename('fullpath')));
[~, ~, entries] = ReadPlatformCatalog(fullfile(root,kind), required, excluded);
if ~isempty(opt.Year) && ~strcmpi(string(opt.Year), 'All Year')
    if strcmpi(string(opt.Year), 'Unknown Year')
        entries = entries(isnan([entries.Year]));
    else
        year = str2double(string(opt.Year));
        validateattributes(year, {'double'}, {'integer','finite','scalar'});
        entries = entries([entries.Year] == year);
    end
end
if ~isempty(entries)
    [~, order] = sort_nat({entries.Name});
    entries = entries(order);
end
end
