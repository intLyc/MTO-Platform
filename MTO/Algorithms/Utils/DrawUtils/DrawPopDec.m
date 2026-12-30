classdef DrawPopDec < handle

%% Draw Dynamic Population in Decision Space
% Example:
% dpd = DrawPopDec(Algo, Prob); % Initialize Object
% while Algo.notTerminated(Prob, population) % Main Loop
% dpd.update(Algo, Prob, population); % Dynamic Update Population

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
    function obj = DrawPopDec(Algo, Prob)
        % Use consistent subplot layouts and window sizes to avoid stretching crowded plots.
        [rows, cols] = PlotGridSize(Prob.T);
        obj.fig = figure('Position', PlotFigurePosition(rows, cols, [320, 260]));
        obj.tiled = tiledlayout(obj.fig, rows, cols);
        obj.tiled.TileSpacing = 'compact';
        obj.tiled.Padding = 'compact';
        title(obj.tiled, [Algo.Name, ' on ', Prob.Name]);
        xlabel(obj.tiled, 'Dimension');
        ylabel(obj.tiled, 'Unified Decision Variables');
        obj.TaskAxes = gobjects(1, Prob.T);
        obj.hplot = cell(1, Prob.T);

        for t = 1:Prob.T
            ax = nexttile(obj.tiled);
            obj.TaskAxes(t) = ax;
            obj.hplot{t} = {};
            hold(ax, 'on');
            if Prob.D(t) == 1
                xlim(ax, [.5, 1.5]);
                xticks(ax, 1);
            else
                xlim(ax, [1, Prob.D(t)]);
            end
            ylim(ax, [0, 1]);
            title(ax, ['Task ', num2str(t)]);
            grid(ax, 'on');
            % Keep plot box proportions fixed when resizing the window.
            pbaspect(ax, [4, 3, 1]);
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
                Pop{t}, 'Dec', Prob.D(t));
        end
        title(obj.tiled, [Algo.Name, ' on ', Prob.Name, ' Gen=', num2str(Algo.Gen)]);
        drawnow;
    end

    function obj = close(obj)
        if isgraphics(obj.fig), close(obj.fig); end
    end
end
end
