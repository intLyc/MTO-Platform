function [values, text] = NumericParameterVector(values, count, key)
%NUMERICPARAMETERVECTOR Parse numbers without evaluating parameter text.
% With no requested length, only recognize a finite list of two or more.
if (ischar(values) && isrow(values)) || isStringScalar(values)
    raw = strtrim(char(values));
    if startsWith(raw, '[') && endsWith(raw, ']')
        raw = strtrim(raw(2:end-1));
    end
    values = str2double(regexp(raw, '\s*[,;]\s*|\s+', 'split'));
end
if isempty(count)
    if numel(values)<2 || ~isnumeric(values) || ~isreal(values) || any(~isfinite(values(:)))
        values = [];
        return;
    end
else
    validateattributes(values, {'numeric'}, {'vector','numel',count,'real','finite'}, mfilename, key);
end
values = double(values(:).');
if nargout > 1
    % Preserve the GUI representation unless it would round a custom value.
    text = num2str(values);
    if ~isequal(str2double(strsplit(text)), values)
        text = strtrim(sprintf('%.17g ', values));
    end
end
end
