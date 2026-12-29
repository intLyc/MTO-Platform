function file = mto_output_path(file, overwrite)
% Resolve against the caller's working directory, independently of the MATLAB path.
if nargin < 2, overwrite = false; end
validateattributes(overwrite, {'logical','numeric'}, {'scalar','binary'});
if ~(isStringScalar(file) || ischar(file) && isrow(file)) || strlength(file) == 0
    error('MToP:OutputPath', 'Specify a nonempty output filename.');
end
file = char(file);
[folder, name, ext] = fileparts(file);
if isempty(name) || isfolder(file)
    error('MToP:OutputPath', 'Expected a filename, got "%s".', file);
end
if isempty(folder)
    folder = pwd;
elseif ~startsWith(folder, filesep) && ~(ispc && ~isempty(regexp(folder, '^[A-Za-z]:[\\/]|^/', 'once')))
    folder = fullfile(pwd, folder);
end
if ~isfolder(folder)
    [ok, message] = mkdir(folder);
    if ~ok, error('MToP:OutputFolder', '%s', message); end
end
file = fullfile(folder, [name ext]);
if ~overwrite && isfile(file)
    error('MToP:FileExists', 'File already exists: %s. Set Overwrite to true to replace it.', file);
end
end
