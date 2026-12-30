function rank = rankByFeasibility(objectives, violations, varargin)
%RANKBYFEASIBILITY Rank a single objective by violation first. Extra 1.x arguments are ignored.
objectives = reshape(objectives, length(objectives), 1);
violations = reshape(violations, length(violations), 1);
[~, rank] = sortrows([violations, objectives], [1, 2]);
rank = rank';
end
