function indices = mto_indices(request, names)
% Preserve the requested order. Names must resolve to exactly one position.
if isempty(request) || isequal(request, ':') || isequal(request, ":")
    indices = 1:numel(names);
elseif isnumeric(request)
    validateattributes(request, {'numeric'}, {'vector','integer','positive','<=',numel(names)});
    indices = reshape(request, 1, []);
else
    if ischar(request) || isstring(request), request = cellstr(request); end
    if ~iscellstr(request) || ~isvector(request)
        error('MToP:InvalidSelection', 'Specify indices or names.');
    end
    indices = zeros(1, numel(request));
    for i = 1:numel(request)
        hits = find(strcmp(request{i}, names));
        if isempty(hits)
            hits = find(strcmpi(strrep(request{i}, '-', '_'), strrep(names, '-', '_')));
        end
        if numel(hits) ~= 1
            error('MToP:InvalidSelection', 'Expected one match for "%s", found %d. Use an index.', request{i}, numel(hits));
        end
        indices(i) = hits;
    end
end
if numel(unique(indices)) ~= numel(indices)
    error('MToP:InvalidSelection', 'Repeated indices in selection.');
end
end
