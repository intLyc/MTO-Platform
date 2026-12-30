function WriteMTOMatFile(variables, file, overwrite)
%WRITEMTOMATFILE Publish only after all named variables reach the MAT file.
% Keep the temporary file on the destination volume. Serializing a nested
% structure can exceed the default MAT limit even below the in-memory limit.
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
details = whos('variables');
required = fieldnames(variables);
large = details.bytes >= 2^31;
if ~large
    save(temporary,'-struct','variables');
    % A size warning can leave a valid file with a missing variable.
    large = ~all(ismember(required,who('-file',temporary)));
end
if large
    save(temporary,'-struct','variables','-v7.3');
    if ~all(ismember(required,who('-file',temporary)))
        error('MToP:WriteData','Incomplete MAT file. Could not save all variables to "%s".',file);
    end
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
