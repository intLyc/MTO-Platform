function [data, info] = ReadMTOData(file)
%READMTODATA Load the original MTOData value, including custom fields and caches.
arguments
    file {mustBeTextScalar}
end
if ~isfile(file)
    error('MToP:MissingFile', 'Cannot find experiment file "%s".', file);
end
loaded = load(file, '-regexp', '^MTOData$');
if ~isfield(loaded, 'MTOData')
    error('MToP:MissingData', 'The file "%s" does not contain MTOData.', file);
end
data = loaded.MTOData;
if nargout > 1
    info = ValidateMTOData(data);
else
    ValidateMTOData(data);
end
end
