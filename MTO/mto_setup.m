function root = mto_setup()
%MTO_SETUP Add MToP functions to the current session without changing folders.
%   Run once from the MTO directory before constructing objects or using mto_*.
root = fileparts(mfilename('fullpath'));
platformPath = genpath(root);
if startsWith(path, platformPath)
    rehash;
else
    addpath(platformPath);
end
end
