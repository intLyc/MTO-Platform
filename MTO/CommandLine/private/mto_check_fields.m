function mto_check_fields(value, allowed, context)
% Reject misspelled keys instead of silently falling back to defaults.
if ~isstruct(value) || ~isscalar(value)
    error('MToP:Configuration','Expected one %s object.',context);
end
extra = setdiff(fieldnames(value),allowed);
if ~isempty(extra)
    error('MToP:UnknownOption','Unknown %s field: %s.',context,strjoin(extra,', '));
end
end
