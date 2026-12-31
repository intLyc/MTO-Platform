classdef DrawPopObj < handle

%% Draw Dynamic Population in Objective Space
% Example:
% dpo = DrawPopObj(Algo, Prob); % Initialize Object
% while Algo.notTerminated(Prob, population) % Main Loop
% dpo.update(Algo, Prob, population); % Dynamic Update Population

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

properties (SetAccess = private)
    fig
    tiled
    TaskAxes
    hplot
end

methods
    function obj = DrawPopObj(Algo, Prob)
        % Use consistent subplot layouts and window sizes to avoid stretching crowded plots.
        [rows, cols] = PlotGridSize(Prob.T);
        obj.fig = figure('Position', PlotFigurePosition(rows, cols, [300, 300]));
        obj.tiled = tiledlayout(obj.fig, rows, cols);
        obj.tiled.TileSpacing = 'compact';
        obj.tiled.Padding = 'compact';
        title(obj.tiled, [Algo.Name, ' on ', Prob.Name]);
        obj.TaskAxes = gobjects(1, Prob.T);
        obj.hplot = cell(1, Prob.T);

        optimum = MetricReferenceRows(Prob.getReference(),false);
        for t = 1:Prob.T
            ax = nexttile(obj.tiled);
            obj.TaskAxes(t) = ax;
            M = Prob.M(t);
            if M == 2
                % draw optimum
                s = scatter(ax, optimum{t}(:, 1), optimum{t}(:, 2));
                s.MarkerEdgeColor = 'none';
                s.MarkerFaceAlpha = 0.65;
                s.MarkerFaceColor = [.2, .2, .2];
                s.SizeData = 3;
                hold(ax, 'on');

                % draw objs
                obj.hplot{t} = scatter(ax, [], []);
                obj.hplot{t}.MarkerEdgeColor = [0, 0.4470, 0.7410];
                obj.hplot{t}.MarkerFaceAlpha = 0.65;
                obj.hplot{t}.MarkerFaceColor = [0, 0.4470, 0.7410];
                obj.hplot{t}.SizeData = 40;
                xlabel(ax, '$f_1$', 'interpreter', 'latex');
                ylabel(ax, '$f_2$', 'interpreter', 'latex');
                grid(ax, 'on');
            elseif M == 3
                % draw optimum
                s = scatter3(ax, optimum{t}(:, 1), optimum{t}(:, 2), optimum{t}(:, 3));
                s.MarkerEdgeColor = 'none';
                s.MarkerFaceAlpha = 0.65;
                s.MarkerFaceColor = [.5, .5, .5];
                s.SizeData = 3;
                hold(ax, 'on');

                % draw objs
                obj.hplot{t} = scatter3(ax, [], [], []);
                obj.hplot{t}.MarkerEdgeColor = [0, 0.4470, 0.7410];
                obj.hplot{t}.MarkerFaceAlpha = 0.65;
                obj.hplot{t}.MarkerFaceColor = [0, 0.4470, 0.7410];
                obj.hplot{t}.SizeData = 40;
                xlabel(ax, '$f_1$', 'interpreter', 'latex');
                ylabel(ax, '$f_2$', 'interpreter', 'latex');
                zlabel(ax, '$f_3$', 'interpreter', 'latex');
                view(ax, [135 30]);
                grid(ax, 'on');
            else
                obj.hplot{t} = {};
                hold(ax, 'on');
                xlabel(ax, 'Dimension', 'interpreter', 'latex');
                ylabel(ax, '$f$', 'interpreter', 'latex');
            end
            title(ax, ['Task ', num2str(t)]);
            % Keep plot box proportions fixed when resizing the window.
            if M <= 3
                pbaspect(ax, [1, 1, 1]);
            else
                pbaspect(ax, [4, 3, 1]);
            end
        end
        drawnow;
    end

    function obj = update(obj, Algo, Prob, Pop)
        if ~isgraphics(obj.fig), return; end
        if ~iscell(Pop)
            Pop = MF2MP(Pop, Prob.T);
        end
        for t = 1:Prob.T
            obj.hplot{t} = updatePopulationPlot(obj.TaskAxes(t), obj.hplot{t}, ...
                Pop{t}, 'Obj', Prob.M(t));
        end
        title(obj.tiled, [Algo.Name, ' on ', Prob.Name, ' Gen=', num2str(Algo.Gen)]);
        drawnow;
    end

    function obj = close(obj)
        if isgraphics(obj.fig), close(obj.fig); end
    end
end
end
