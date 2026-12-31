function valid = IsCheckpointGrid(values,count,tasks)
%ISCHECKPOINTGRID Recorded evaluations may repeat, but cannot go backwards.
valid = isnumeric(values) && isreal(values) && ~isempty(values);
if ~valid, return; end
if nargin < 3
    if ~isvector(values) || numel(values) ~= count, valid = false; return; end
    values = values(:).';
elseif ~isequal(size(values),[tasks,count])
    valid = false;
    return;
end
valid = all(isfinite(values) & values >= 0,'all') && ...
    all(values(:,2:end) >= values(:,1:end-1),'all');
end
