function [file, folder] = SelectMTOFile(owner, action, filter, title, varargin)
%SELECTMTOFILE Share the last confirmed folder across standard file dialogs.
% The 'folder' action returns the selected directory or 0 in both outputs.
initial = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if ispref('MToP','LastFolder')
    previous = getpref('MToP','LastFolder');
    if (ischar(previous) || isStringScalar(previous)) && isfolder(previous)
        initial = char(previous);
    end
end
if ~endsWith(initial,filesep), initial = [initial filesep]; end

% The native chooser can appear behind the app. Restore the original
% window on selection, cancellation or a dialog error.
if isgraphics(owner) && strcmp(owner.Visible,'on')
    restore = onCleanup(@() restoreWindow(owner));
    owner.Visible = 'off';
end
if strcmp(action,'folder')
    folder = uigetdir(initial,title);
    file = folder;
elseif strcmp(action,'save')
    if ~isempty(varargin), initial = fullfile(initial,varargin{1}); end
    [file,folder] = uiputfile(filter,title,initial);
else
    [file,folder] = uigetfile(filter,title,initial,varargin{:});
end
if ~isequal(file,0) && isfolder(folder)
    try
        setpref('MToP','LastFolder',folder);
    catch err
        warning('MToP:LastFolder','Could not remember the selected folder. %s',err.message);
    end
end
end

function restoreWindow(owner)
if ~isgraphics(owner), return; end
owner.Visible = 'on';
figure(owner);
drawnow;
end
