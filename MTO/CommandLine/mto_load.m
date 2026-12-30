function [data, info] = mto_load(file)
%MTO_LOAD Read a GUI or command-line experiment.
%   D = mto_load('Comparison.mat');
%   [D,info] = mto_load(file) also reports history
%   lengths, variable-length repetitions and unaligned decision histories.
%   FinalObjectiveOnly marks final populations saved with a longer CV history.
%   Existing MTOData is returned as stored. See also ReadMTOData.

session = mto_session('path'); %#ok<NASGU>
if nargout > 1
    [data, info] = ReadMTOData(file);
else
    data = ReadMTOData(file);
end
end
