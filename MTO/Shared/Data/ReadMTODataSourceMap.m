function [tf, axes] = ReadMTODataSourceMap(meta, data, requireFields)
%READMTODATASOURCEMAP Validate the source indices and optionally expand the axes.
% Inspection and replay can read older maps without extension fields.
if nargin < 3, requireFields = true; end
axes = {};
tf = isstruct(meta) && isscalar(meta) && ...
    all(isfield(meta, {'Sources','SourceIndex','SourceAxes'})) && iscell(meta.Sources) && ...
    iscell(meta.SourceAxes) && numel(meta.SourceAxes) == 3 && isnumeric(meta.SourceIndex) && isreal(meta.SourceIndex) && ...
    isequal(size(meta.SourceIndex),size(data.Results));
if ~tf, return; end
ids = unique(meta.SourceIndex(:));
shape = [numel(data.Problems),numel(data.Algorithms),double(data.Reps)];
axes = reshape(meta.SourceAxes,1,[]);
tf = all(ids >= 1 & ids <= numel(meta.Sources) & ids == fix(ids)) && ...
    all(cellfun(@(s) validSource(s,requireFields),meta.Sources(ids))) && ...
    all(cellfun(@(a) isnumeric(a) && isreal(a),axes));
if ~tf, return; end
expanded = all(cellfun(@(a) isequal(size(a),size(meta.SourceIndex)),axes));
tf = expanded || isequal(cellfun(@numel,axes),shape);
if ~tf || nargout < 2, return; end
% Accept earlier maps with three vectors. Per-record indices also cover
% nested merges whose inputs have different local coordinate systems.
if ~expanded, [axes{1:3}] = ndgrid(axes{:}); end
end

function valid = validSource(source,requireFields)
valid = isstruct(source) && isscalar(source) && isfield(source,'Shape') && ...
    isnumeric(source.Shape) && isreal(source.Shape) && numel(source.Shape) == 3;
if ~valid, return; end
shape = source.Shape(:);
valid = all(isfinite(shape) & shape >= 1 & shape == fix(shape));
if requireFields
    valid = valid && isfield(source,'Fields') && isstruct(source.Fields) && isscalar(source.Fields);
end
end
