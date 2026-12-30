function figs = PlotExperimentParetoFront(result, options)
% Draw median-run Pareto populations from the GUI or mto_plot.
if nargin == 1, options = []; end
figs = PlotExperimentRows(result, options, 'Pareto', @drawRow);
end

function [handles, labels, aspect] = drawRow(ax, result, row, algorithms, ~, style)
handles = gobjects(1, 0);
labels = {};
M = size(result.ParetoData.Obj{row, 1, 1}, 2);
% A single untyped row in a standalone legacy result may be an HV point.
if M <= 3 && ~isempty(result.ParetoData.Optimum) && size(result.ParetoData.Optimum{row}, 1) >= 2
    handles(end+1) = drawReference(ax, result.ParetoData.Optimum{row}, M, style);
    labels{end+1} = 'Pareto Front';
    hold(ax, 'on');
end

for j = 1:numel(algorithms)
    % Use the same repetition as the Experiment module, including even counts.
    algo = algorithms(j);
    metric_data = squeeze(result.TableData(row, algo, :));
    [~, rank] = sort(metric_data);
    mid_idx = rank(ceil(end / 2));
    data = result.ParetoData.Obj{row, algo, mid_idx};
    color = style.ColorOrder(mod(j-1, size(style.ColorOrder, 1))+1, :);
    if M == 2 || M == 3
        if M == 2
            h = scatter(ax, data(:, 1), data(:, 2));
        else
            h = scatter3(ax, data(:, 1), data(:, 2), data(:, 3));
        end
        h.MarkerEdgeColor = color;
        h.MarkerFaceAlpha = style.PointAlpha;
        h.MarkerFaceColor = color;
        h.SizeData = style.PopulationPointSize;
        hold(ax, 'on');
    else
        % Parallel coordinates use the original (unscaled) objectives.
        for k = 1:size(data, 1)
            h = plot(ax, data(k, :));
            h.Color = color;
            h.LineWidth = style.LineWidth;
            hold(ax, 'on');
        end
        if isempty(data), continue; end
    end
    labels{end+1} = strrep(result.ColumnName{algo}, '_', '\_');
    handles(end+1) = h;
end

if M == 2 || M == 3
    xlabel(ax, '$f_1$', 'interpreter', 'latex');
    ylabel(ax, '$f_2$', 'interpreter', 'latex');
    if M == 3
        zlabel(ax, '$f_3$', 'interpreter', 'latex');
        view(ax, [135 30]);
    end
    aspect = [1, 1, 1];
else
    xlabel(ax, 'Dimension', 'interpreter', 'latex');
    ylabel(ax, '$f$', 'interpreter', 'latex');
    aspect = [4, 3, 1];
end
end

function h = drawReference(ax, front, M, style)
if M == 2
    x = squeeze(front(:, 1));
    y = squeeze(front(:, 2));

    [x, sortIdx] = sort(x);
    y = y(sortIdx);

    N = length(x);
    sampleSize = 100;
    if N > sampleSize * 3
        indices = round(linspace(1, N, sampleSize));
        sampledX = x(indices);
        sampledY = y(indices);
    else
        sampledX = x;
        sampledY = y;
    end

    % Calculate threshold for Pareto front plot
    distArray = sqrt(diff(sampledX).^2 + diff(sampledY).^2);
    distMean = mean(distArray);
    distStd  = std(distArray);
    autoThreshold = distMean + 2 * distStd;

    xPlot = [];
    yPlot = [];
    for idx = 1:length(sampledX)-1
        xPlot(end+1) = sampledX(idx);
        yPlot(end+1) = sampledY(idx);
        % if dist exceed threshold, insert [NaN, NaN]
        if distArray(idx) > autoThreshold
            xPlot(end+1) = NaN;
            yPlot(end+1) = NaN;
        end
    end
    xPlot(end+1) = sampledX(end);
    yPlot(end+1) = sampledY(end);

    h = plot(ax, xPlot, yPlot);
    h.Color = style.ReferenceLineColor;
    h.LineWidth = style.ReferenceLineWidth;
else
    h = scatter3(ax, front(:, 1), front(:, 2), front(:, 3));
    h.MarkerEdgeColor = 'none';
    h.MarkerFaceAlpha = style.PointAlpha;
    h.MarkerFaceColor = style.ReferencePointColor;
    h.SizeData = style.ReferencePointSize;
end
end
