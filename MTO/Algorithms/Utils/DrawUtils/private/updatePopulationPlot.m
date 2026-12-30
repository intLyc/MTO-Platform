function handles = updatePopulationPlot(ax, handles, population, space, width)
% Refresh one task on its own axes, even when it temporarily has no rows.
isDecision = strcmp(space, 'Dec');
if isDecision
    count = numel(population);
    color = [.2, .2, .2];
else
    values = [];
    if ~isempty(population), values = population.Objs; end
    if isempty(values), values = zeros(0, width); end
    if ~iscell(handles)
        % A scatter series is shared by all individuals on this task.
        if width == 2
            set(handles, 'XData', values(:, 1), 'YData', values(:, 2));
        else
            set(handles, 'XData', values(:, 1), 'YData', values(:, 2), 'ZData', values(:, 3));
        end
        return;
    end
    count = size(values, 1);
    color = [0, 0.4470, 0.7410];
end

% Parallel coordinates use one line per individual. Retain existing handles.
previous = numel(handles);
if count < previous
    delete([handles{count + 1:end}]);
    handles(count + 1:end) = [];
elseif count > previous
    handles{count} = [];
end
for i = 1:count
    if isDecision
        row = population(i).Dec;
        row = row(1:min(width, numel(row)));
    else
        row = values(i, 1:width);
    end
    if i > previous
        handles{i} = line(ax, 1:numel(row), row, 'Color', color, 'LineWidth', 1);
        if width == 1, handles{i}.Marker = '.'; end
    else
        set(handles{i}, 'XData', 1:numel(row), 'YData', row);
    end
end
end
