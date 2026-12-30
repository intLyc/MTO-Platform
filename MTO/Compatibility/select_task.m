function [index] = select_task(table)
%SELECT_TASK Deprecated. Use selectSourceTask instead.
% This 1.x entry point will be removed in a future release.
% See also selectSourceTask.
[index] = selectSourceTask(table);
end
