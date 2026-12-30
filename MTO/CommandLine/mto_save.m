function path = mto_save(MTOData, file, options)
%MTO_SAVE Write a GUI-compatible MAT file and return its absolute path.
%   path = mto_save(D, 'Results/Comparison.mat');
%   path = mto_save(D, path, 'Overwrite', true);

arguments
    MTOData
    file {mustBeTextScalar}
    options.Overwrite (1,1) = false
end
session = mto_session('path'); %#ok<NASGU>
ValidateMTOData(MTOData);
[~, name, ext] = fileparts(file);
if isempty(name) || ~strcmpi(ext, '.mat')
    error('MToP:InvalidDataFile', 'Specify a .mat output file.');
end
path = mto_output_path(file, options.Overwrite);
WriteMTOData(MTOData, path, options.Overwrite);
end
