function [objects, labels] = mto_resolve(items, kind)
% Resolve catalog names/configurations and already constructed MATLAB objects.
if isstring(items), items = cellstr(items); end
if isstruct(items), items = num2cell(items); end
if ~iscell(items), items = {items}; end
if ~isvector(items) || isempty(items), error('MToP:EmptySelection','Select at least one entry for %s.',kind); end
items = items(:).';
root = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),kind);
required = {{'Single-task','Multi-task','Many-task'}, ...
    {'Single-objective','Multi-objective','Many-objective'}};
catalog = [];
if numel(items) > 15 && ~all(cellfun(@isobject,items)), catalog = mto_list(kind); end
objects = cell(size(items));
labels = cell(size(items));
isProblem = strcmp(kind,'Problems');
type = 'Algorithm';
if isProblem, type = 'Problem'; end
for i = 1:numel(items)
    item = items{i};
    labels{i} = {};
    if isa(item,type) && isscalar(item)
        objects{i} = item;
        [~,~,entry] = ReadPlatformCatalog(root,required,{},which(class(item)));
        if isscalar(entry), labels{i} = entry.Labels; end
        continue;
    end
    if ischar(item) || isStringScalar(item), item = struct('Name',item); end
    allowed = {'Name','Parameters','DisplayName'};
    if isProblem, allowed = {'Name','Parameters','DisplayName','N','maxFE'}; end
    mto_check_fields(item,allowed,kind);
    if ~isfield(item,'Name') || ~(ischar(item.Name) && isrow(item.Name) || isStringScalar(item.Name))
        error('MToP:Configuration','Each entry in %s needs a Name.',kind);
    end
    entries = catalog;
    if isempty(entries)
        name = strrep(char(item.Name),'-','_');
        if ~isvarname(name), error('MToP:UnknownEntry','Invalid catalog name: %s.',name); end
        files = which(name,'-all');
        if isscalar(files)
            [~,~,entries] = ReadPlatformCatalog(root,required,{},files{1});
        end
        % Resolve case differences and detect ambiguity or shadowing.
        if isempty(entries)
            catalog = mto_list(kind);
            entries = catalog;
        end
    end
    [info, object] = mto_catalog_entry(item.Name,kind,entries);
    if ~isa(object,type), error('MToP:CatalogType','%s is not a %s.',info.Name,type); end
    labels{i} = info.Labels;
    if isfield(item,'DisplayName')
        mustBeTextScalar(item.DisplayName);
        object.Name = char(item.DisplayName);
    end
    overrides = struct();
    if isfield(item,'Parameters'), overrides = item.Parameters; end
    if ~isstruct(overrides) || ~isscalar(overrides)
        error('MToP:Configuration','Parameters must be one object for %s.',info.Name);
    end
    if isProblem
        for key = {'N','maxFE'}
            if ~isfield(item,key{1}), continue; end
            if isfield(overrides,key{1}), error('MToP:DuplicateParameter','Duplicate %s.',key{1}); end
            overrides.(key{1}) = item.(key{1});
        end
    end
    if ~isempty(fieldnames(overrides)), configure(object,overrides); end
    objects{i} = object;
end
end

function configure(object, overrides)
params = ExperimentParameters(object);
keys = {params.Key};
mto_check_fields(overrides,keys,class(object));
values = {params.Value};
changed = find(ismember(keys,fieldnames(overrides)));
for j = changed
    value = overrides.(keys{j});
    if isa(object,'CMO_LKT') && ismember(keys{j},{'F','CR'})
        if ~isnumeric(value)
            error('MToP:ParameterType','CMO_LKT.%s requires three numbers.',keys{j});
        end
        values{j} = CMO_LKT.vectorText(CMO_LKT.parameterVector(value,keys{j}));
        continue;
    end
    original = str2double(params(j).Value);
    if ~isscalar(original) || ~isreal(original) || ~isfinite(original)
        error('MToP:ParameterType','%s.%s requires a configured MATLAB object.',class(object),keys{j});
    end
    validateattributes(value,{'numeric','logical'},{'scalar','real','finite'},class(object),keys{j});
    if ismember(keys{j},{'N','maxFE','T','Dim','D'})
        validateattributes(value,{'numeric'},{'positive','integer'},class(object),keys{j});
    end
    if ismember(keys{j},{'RMP','CR'})
        validateattributes(value,{'numeric'},{'>=',0,'<=',1},class(object),keys{j});
    end
    values{j} = sprintf('%.17g',double(value));
end
% Leave unchanged algorithm defaults intact, including on replay.
if isa(object,'Algorithm') && (isequal(values(changed),{params(changed).Value}) || ...
        isequal(str2double(values(changed)),str2double({params(changed).Value})))
    return;
end
try
    object.setParameter(values);
catch err
    error('MToP:ParameterSetter','%s.setParameter failed: %s',class(object),err.message);
end
% Some suites derive a default budget when dimensions change. Apply an
% explicit run budget last, exactly as with a second edit in the GUI.
if isa(object,'Problem') && isfield(overrides,'maxFE') && object.maxFE ~= overrides.maxFE
    object.setRunParameter({sprintf('%.17g',object.N),sprintf('%.17g',overrides.maxFE)});
end
actual = ExperimentParameters(object);
if isa(object,'Algorithm')
    % A misaligned setter can change parameters that were never requested.
    if ~isequal({actual.Key},keys)
        error('MToP:ParameterMismatch','%s changed its parameter list during configuration.',class(object));
    end
    changed = 1:numel(params);
end
for j = changed
    k = find(strcmp(keys{j},{actual.Key}));
    if isscalar(k) && strcmp(actual(k).Value,values{j}), continue; end
    if ~isscalar(k) || ~isequal(str2double(actual(k).Value),str2double(values{j}))
        error('MToP:ParameterMismatch','%s did not accept %s = %s.',class(object),keys{j},values{j});
    end
end
end
