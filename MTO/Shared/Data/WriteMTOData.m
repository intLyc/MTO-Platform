function WriteMTOData(MTOData, file, overwrite)
%WRITEMTODATA Publish a complete experiment only after saving it successfully.
% The GUI and legacy runner already confirm or allow replacement. mto_save
% passes its own overwrite option and validates user-provided data first.
if nargin < 3, overwrite = true; end
file = char(file);
[folder, name, ext] = fileparts(file);
if isempty(folder), folder = pwd; end
if isempty(ext), ext = '.mat'; end
file = fullfile(folder, [name ext]);
if isempty(name) || isfolder(file)
    error('MToP:OutputPath', 'Expected an experiment filename, got "%s".', file);
end
temporary = [tempname(folder) '.mat'];
cleanup = onCleanup(@() removeTemporary(temporary));
% The default MAT version may omit individual variables of 2 GiB or more.
details = whos('MTOData');
if details.bytes >= 2^31
    save(temporary, 'MTOData', '-v7.3');
else
    save(temporary, 'MTOData');
end
if ~overwrite && isfile(file)
    error('MToP:FileExists', 'File already exists: %s. Set Overwrite to true to replace it.', file);
end
[ok, message] = movefile(temporary, file);
if ~ok, error('MToP:WriteData', '%s', message); end
end

function removeTemporary(file)
if isfile(file), delete(file); end
end
