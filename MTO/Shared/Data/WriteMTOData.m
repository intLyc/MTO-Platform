function WriteMTOData(MTOData, file, overwrite)
%WRITEMTODATA Publish a complete experiment only after saving it successfully.
% The GUI and legacy runner already confirm or allow replacement. mto_save
% passes its own overwrite option and validates user-provided data first.
if nargin < 3, overwrite = true; end
WriteMTOMatFile(struct('MTOData',MTOData),file,overwrite);
end
