function [best, worst] = ExperimentTableHighlights(values, view, minimize, highlight)
%EXPERIMENTTABLEHIGHLIGHTS Best cells feed LaTeX. Worst cells are GUI-only.
best = zeros(size(view));
worst = false(size(view));
if strcmp(highlight, 'None') || isempty(values) || size(values, 2) <= 1, return; end
n = size(values, 1);
if minimize
    bestValues = min(values, [], 2);
else
    bestValues = max(values, [], 2);
end
best(1:n, :) = values == bestValues;
if strcmp(highlight, 'Best&Worst')
    if minimize, worstValues = max(values, [], 2);
    else, worstValues = min(values, [], 2); end
    % A failed run takes precedence over finite values in its row.
    missing = isnan(values);
    worst(1:n, :) = missing | (~any(missing, 2) & values == worstValues);
end
if size(view, 1) == n + 2
    % Friedman ranking highlights are based on the displayed two decimals.
    ranks = cellfun(@str2double, view(n + 1, :));
    best(n + 1, :) = ranks == min(ranks);
end
end
