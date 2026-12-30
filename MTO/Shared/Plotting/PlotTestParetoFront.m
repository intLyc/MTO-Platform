function PlotTestParetoFront(app)
% Draw Test Pareto fronts and populations on app.TUIAxes.
% Edit this file to customize the plot; app provides the current GUI data and controls.

style = PlotStyle();

% update figure axes

if isempty(app.TData)
    return;
end

cla(app.TUIAxes, 'reset');

if max(app.TData.Problems(1).M) ~= 2 || min(app.TData.Problems(1).M) ~= 2
    return;
end

% Read the final feasible nondominated population directly, even if the
% problem defines no front, or retains only its final objectives.
record = app.TData.Results(1,1,1);
refs = TestTaskReferences(app);
fronts = MetricReferenceRows(refs,false);

labels = cell(1,2*numel(refs));
handles = gobjects(size(labels));
count = 0;
color_list = style.ColorOrder;
for j = 1:app.TData.Problems(1).T
    color = color_list(mod(j-1, size(color_list, 1))+1, :);
    if ~isempty(fronts{j})
        optimum = fronts{j};
        count = count+1;
        handles(count) = scatter(app.TUIAxes, optimum(:, 1), optimum(:, 2), ...
            style.ReferencePointSize, 'MarkerEdgeColor', color, 'MarkerFaceColor', color, 'MarkerFaceAlpha', style.PointAlpha);
        hold(app.TUIAxes, 'on');
        labels{count} = sprintf('T%d Pareto Front',j);
    elseif ~isempty(refs(j).HVPoint)
        point = refs(j).HVPoint;
        count = count+1;
        handles(count) = scatter(app.TUIAxes,point(1),point(2),style.PopulationPointSize,color,'x');
        hold(app.TUIAxes, 'on');
        [issue,~] = CheckMetricReference('HV_RefPoint',refs(j));
        if isempty(issue)
            labels{count} = sprintf('T%d HV point',j);
        else
            labels{count} = sprintf('T%d HV point (invalid)',j);
        end
    end
    % Population visibility must not depend on a reference front being available.
    population = NondominatedMetricFront(ReadFeasibleMetricFront(record,j,size(record.CV,2)));
    if ~isempty(population)
        count = count+1;
        handles(count) = scatter(app.TUIAxes, population(:, 1), population(:, 2), ...
            style.PopulationPointSize, 'MarkerEdgeColor', color, 'MarkerFaceColor', color, 'MarkerFaceAlpha', style.PointAlpha);
        hold(app.TUIAxes, 'on');
        labels{count} = sprintf('T%d Population',j);
    end
end

xlabel(app.TUIAxes, '$f_1$', 'interpreter', 'latex');
ylabel(app.TUIAxes, '$f_2$', 'interpreter', 'latex');
if count>0, legend(app.TUIAxes, handles(1:count), labels(1:count), 'Location', 'best'); end
grid(app.TUIAxes, 'on');
pbaspect(app.TUIAxes, [1, 1, 1]);
PlotStyle(app.TUIAxes, 'Test');
end
