function [values, view] = SummarizeExperimentTable(raw, minimize, show, format)
%SUMMARIZEEXPERIMENTTABLE Reduce repetitions before formatting or testing.
% Mean&Std uses the unrounded mean for highlighting and test direction.
switch show
    case {'Mean', 'Mean&Std'}
        values = mean(raw, 3, 'omitnan');
    case 'Std'
        values = std(raw, 0, 3, 'omitnan');
    case 'Median'
        values = median(raw, 3, 'omitnan');
    case 'Best'
        if minimize, values = min(raw, [], 3);
        else, values = max(raw, [], 3); end
    case 'Worst'
        if minimize, values = max(raw, [], 3);
        else, values = min(raw, [], 3); end
        values(any(isnan(raw), 3)) = NaN;
    otherwise
        error('MToP:TableShow', 'Unknown table view "%s".', show);
end
if nargout < 2, return; end
if strcmp(show, 'Mean&Std')
    x = zeros(size(values, 1), 2 * size(values, 2));
    x(:, 1:2:end) = values;
    x(:, 2:2:end) = std(raw, 0, 3, 'omitnan');
    view = sprintfc(format, x);
else
    view = sprintfc(format, values);
end
end
