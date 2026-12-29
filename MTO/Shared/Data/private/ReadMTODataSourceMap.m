function [tf, axes] = ReadMTODataSourceMap(meta, data)
%READMTODATASOURCEMAP Validate the source indices and optionally expand the axes.
axes = {};
tf = isstruct(meta) && isscalar(meta) && ...
    all(isfield(meta, {'Sources','SourceIndex','SourceAxes'})) && iscell(meta.Sources) && ...
    iscell(meta.SourceAxes) && numel(meta.SourceAxes) == 3 && isnumeric(meta.SourceIndex) && ...
    isequal(size(meta.SourceIndex),size(data.Results));
if ~tf, return; end
ids = unique(meta.SourceIndex(:));
shape = [numel(data.Problems),numel(data.Algorithms),double(data.Reps)];
axes = reshape(meta.SourceAxes,1,[]);
tf = all(ids >= 1 & ids <= numel(meta.Sources) & ids == fix(ids)) && ...
    all(cellfun(@(s) isstruct(s) && isscalar(s) && all(isfield(s,{'Fields','Shape'})) && ...
        isstruct(s.Fields) && isscalar(s.Fields) && isnumeric(s.Shape) && numel(s.Shape) == 3, meta.Sources(ids))) && ...
    all(cellfun(@isnumeric,axes)) && (isequal(cellfun(@numel,axes),shape) || ...
    all(cellfun(@(a) isequal(size(a),size(meta.SourceIndex)), axes)));
if ~tf || nargout < 2, return; end
% Accept earlier maps with three vectors. Per-record indices also cover
% nested merges whose inputs have different local coordinate systems.
axes = meta.SourceAxes;
if ~all(cellfun(@(a) isequal(size(a),size(meta.SourceIndex)), axes))
    [axes{1:3}] = ndgrid(axes{:});
end
end
