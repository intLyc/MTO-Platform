function [spec, dependencies] = MetricDefinition(name, parents)
%METRICDEFINITION Read an optional JSON declaration after the catalog tags.
% Treat names in an archive as data. Never dispatch a function to read its
% definition, and never read a definition outside the installed Metrics tree.
spec = struct('Reference','','Base','','Calculator','','Normalization','', ...
    'SampleFrom',Inf,'Aggregate','','Input','Results','History',false,'Competitive',false);
dependencies = {};
if nargin < 2, parents = {}; end
if ~isvarname(name), return; end
root = fileparts(fileparts(mfilename('fullpath')));
file = which(name);
if ~startsWith(file,[root filesep]) || ~endsWith(file,'.m')
    if ~isempty(parents)
        error('MToP:MetricDependency','Base metric %s for %s is unavailable.',name,parents{end});
    end
    return;
end
if any(strcmpi(name,parents))
    error('MToP:MetricDependency','Cyclic dependency for metric %s.',name);
end
fid = fopen(file,'r');
if fid < 0, return; end
closeFile = onCleanup(@() fclose(fid));
fgetl(fid);
header = fgetl(fid);
declaration = fgetl(fid);
clear closeFile;
prefix = '% MToP ';
if ~ischar(header) || ~startsWith(header,'% <')
    if ~isempty(parents)
        error('MToP:MetricDependency','%s is not a catalog metric.',name);
    end
    return;
end
if ~ischar(declaration) || ~startsWith(declaration,[prefix '{']), return; end
try
    values = jsondecode(declaration(numel(prefix)+1:end));
catch err
    error('MToP:MetricDefinition','Invalid declaration in %s. %s',name,err.message);
end
if ~isstruct(values) || ~isscalar(values)
    error('MToP:MetricDefinition','Expected a JSON object in %s.',name);
end
keys = fieldnames(values);
for i = 1:numel(keys)
    key = keys{i};
    if ~isfield(spec,key)
        error('MToP:MetricDefinition','Unknown field %s in %s.',key,name);
    end
    spec.(key) = values.(key);
end
for key = {'Base','Calculator','Normalization'}
    value = spec.(key{1});
    if ~ischar(value) || (~isempty(value) && ~isvarname(value))
        error('MToP:MetricDefinition','Invalid %s in %s.',key{1},name);
    end
end
if ~ischar(spec.Reference) || ~any(strcmp(spec.Reference,{'','front','point','pooled'})) || ...
        ~ischar(spec.Aggregate) || ~any(strcmp(spec.Aggregate,{'','taskMean','repetitions'})) || ...
        ~ischar(spec.Input) || ~any(strcmp(spec.Input,{'Results','RunTimes'})) || ...
        ~islogical(spec.Competitive) || ~isscalar(spec.Competitive) || ...
        ~islogical(spec.History) || ~isscalar(spec.History) || ...
        ~isnumeric(spec.SampleFrom) || ~isscalar(spec.SampleFrom) || ~(spec.SampleFrom>0)
    error('MToP:MetricDefinition','Invalid metric declaration in %s.',name);
end
if ~isempty(spec.Base)
    [base, dependencies] = MetricDefinition(spec.Base,[parents,{name}]);
    dependencies{end+1} = spec.Base;
    spec.Reference = base.Reference;
    spec.Calculator = base.Calculator;
    spec.SampleFrom = base.SampleFrom;
end
end
