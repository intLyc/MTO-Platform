function options = mto_run_options(options, aliases, partial)
%MTO_RUN_OPTIONS Resolve input aliases without changing parser or output keys.
% Config and JSON fields are case sensitive. MATLAB name-value pairs follow
% inputParser, including scalar structures in option-name positions.
if nargin < 2, aliases = mto_run_aliases(); end
if nargin < 3, partial = false; end
original = fieldnames(aliases);
preferred = struct2cell(aliases);
used = zeros(size(original));

if isstruct(options)
    options = renameFields(options, true);
elseif iscell(options)
    i = 1;
    while i <= numel(options)
        if isstruct(options{i})
            options{i} = renameFields(options{i}, false);
            i = i + 1;
        else
            options{i} = optionName(options{i}, false);
            i = i + 2;
        end
    end
end

    function value = renameFields(value, exact)
        if ~isscalar(value), return; end
        names = fieldnames(value);
        for k = 1:numel(names)
            old = names{k};
            key = optionName(old, exact);
            if ~strcmp(old, key)
                value.(key) = value.(old);
                value = rmfield(value, old);
            end
        end
    end

    function key = optionName(key, exact)
        if ~(ischar(key) && isrow(key) || isStringScalar(key)), return; end
        if exact
            modern = strcmp(key, preferred);
            legacy = strcmp(key, original);
        else
            modern = strcmpi(key, preferred);
            legacy = strcmpi(key, original);
            if partial && ~any(modern)
                % Leave abbreviations to MTO_CMD's original inputParser.
                legacy = startsWith(original, key, 'IgnoreCase', true);
            end
        end
        index = find(modern | legacy);
        if ~isscalar(index), return; end
        spelling = 1 + modern(index);
        if used(index) && used(index) ~= spelling
            error('MToP:ConflictingOption','Specify either %s or %s, not both.', ...
                preferred{index}, original{index});
        end
        used(index) = spelling;
        if modern(index), key = original{index}; end
    end
end
