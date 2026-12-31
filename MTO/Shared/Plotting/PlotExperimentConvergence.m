function figs = PlotExperimentConvergence(result, options)
% Draw convergence curves and confidence ranges from the GUI or mto_plot.
if nargin == 1, options = []; end
figs = PlotExperimentRows(result, options, 'Convergence', @drawRow);
end

function [handles, labels, aspect] = drawRow(ax, result, row, algo_list, options, style)
mode = options.Mode;
log_axis = any(strcmp(mode, {'Log', 'Log Range'}));
log_values = strcmp(mode, 'Log Type2');
plot_with_ranges = any(strcmp(mode, {'Log Range', 'Norm Range'}));
handles = gobjects(1, 0);
labels = {};
aspect = [4, 3, 1];
xlim_min = inf;
xlim_max = 0;

for j = 1:length(algo_list)
    if j > length(style.MarkerList)
        marker = 'none';
    else
        marker = style.MarkerList{j};
    end

    % Keep repetitions and checkpoints distinct, including singleton dimensions.
    history = result.ConvergeData.Y(row, algo_list(j), :, :);
    Y_data = reshape(history, size(history, 3), size(history, 4));
    % Use the same successful repetitions as the Experiment mean table.
    y_mean = mean(Y_data, 1, 'omitnan');
    x = reshape(mean(result.ConvergeData.X(row, algo_list(j), :, :), 3), 1, []);
    if isempty(x) || isempty(y_mean), continue; end

    % Log uses original values on a log axis; Type2 plots ln(mean) on a linear axis.
    if log_axis || log_values
        y_mean(y_mean <= 0) = NaN;
    end
    if log_values, y_mean = log(y_mean); end

    % Plot main line
    p = plot(ax, x, y_mean, 'LineStyle', '-', 'Marker', marker, 'LineWidth', style.LineWidth, ...
        'Color', style.ColorOrder(mod(j-1, size(style.ColorOrder, 1))+1, :));

    % Set marker positions
    indices = max(1, round(length(y_mean)/max(1, min(style.MarkerNum,length(y_mean)))));
    if length(x) <= 3
        p.MarkerIndices = indices:indices:length(y_mean);
    elseif length(y_mean) < style.MarkerNum
        p.MarkerIndices = indices+1:indices:length(y_mean)-round(indices/2);
    else
        p.MarkerIndices = indices:indices:length(y_mean)-round(indices/2);
    end
    p.MarkerSize = style.MarkerSize;

    % A confidence interval requires at least two independent runs.
    if plot_with_ranges && size(Y_data, 1) > 1
        sigma = std(Y_data, 0, 1, 'omitnan');
        n = sum(~isnan(Y_data),1);

        % Approximate pointwise 95% confidence interval for the arithmetic mean.
        ci95 = 1.96 * sigma ./ sqrt(n);
        ci95(n < 2) = NaN;
        y_lower = y_mean - ci95;
        y_upper = y_mean + ci95;
        if log_axis
            % A band crossing zero cannot be represented on a logarithmic axis.
            invalid = y_lower <= 0 | y_upper <= 0;
            y_lower(invalid) = NaN;
            y_upper(invalid) = NaN;
        end

        % Separate polygons keep unsupported gaps out of the confidence band.
        valid = isfinite(x) & isfinite(y_lower) & isfinite(y_upper);
        edges = diff([false,valid,false]);
        first = find(edges == 1);
        last = find(edges == -1) - 1;
        hold(ax, 'on');
        for k = find(last > first)
            ids = first(k):last(k);
            h = fill(ax, [x(ids),fliplr(x(ids))], [y_lower(ids),fliplr(y_upper(ids))], ...
                p.Color,'FaceAlpha',style.RangeAlpha,'EdgeColor','none','DisplayName','');
            uistack(h, 'bottom');
            h.Annotation.LegendInformation.IconDisplayStyle = 'off';
        end
    end

    xlim_max = max(xlim_max, x(end));
    xlim_min = min(xlim_min, x(1));
    labels{end+1} = strrep(result.ColumnName{algo_list(j)}, '_', '\_');
    handles(end+1) = p;
    hold(ax, 'on');
end

% Apply the scale after plotting; the first plot can reset axes properties.
if log_axis, ax.YScale = 'log'; end
if isfinite(xlim_min) && isfinite(xlim_max) && xlim_min < xlim_max
    xlim(ax, [xlim_min, xlim_max]);
end
end
