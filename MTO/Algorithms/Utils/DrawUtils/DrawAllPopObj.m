classdef DrawAllPopObj < handle

%% Draw Dynamic Population of All Tasks in One Objective Space
% Example:
% dapo = DrawAllPopObj(Algo, Prob); % Initialize Object
% while Algo.notTerminated(Prob, population) % Main Loop
% dapo.update(Algo, Prob, population); % Dynamic Update Population

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

properties (SetAccess = private)
    fig
    ax
    hplot
end

methods
    function obj = DrawAllPopObj(Algo, Prob)
        obj.fig = figure('Position', [600, 100, 500, 500]);
        obj.ax = axes(obj.fig);
        hold(obj.ax, 'on');
        title(obj.ax, [Algo.Name, ' on ', Prob.Name]);

        % A shared scatter requires the same coordinates for every task.
        M = max(Prob.M);
        shared = all(Prob.M == M);
        if shared && M == 2
            xlabel(obj.ax, '$f_1$', 'interpreter', 'latex');
            ylabel(obj.ax, '$f_2$', 'interpreter', 'latex');
            grid(obj.ax, 'on');
        elseif shared && M == 3
            xlabel(obj.ax, '$f_1$', 'interpreter', 'latex');
            ylabel(obj.ax, '$f_2$', 'interpreter', 'latex');
            zlabel(obj.ax, '$f_3$', 'interpreter', 'latex');
            view(obj.ax, [135 30]);
            grid(obj.ax, 'on');
        else
            xlabel(obj.ax, 'Dimension', 'interpreter', 'latex');
            ylabel(obj.ax, '$f$', 'interpreter', 'latex');
        end

        if shared
            joint = MetricReferenceRows(Prob.getReference(),true);
            alloptimum = joint{1};
        end

        color = colororder(obj.ax);
        if shared && M == 2
            % draw optimum
            s = scatter(obj.ax, alloptimum(:, 1), alloptimum(:, 2));
            s.MarkerEdgeColor = 'none';
            s.MarkerFaceAlpha = 0.65;
            s.MarkerFaceColor = [.2, .2, .2];
            s.SizeData = 3;

            for t = 1:Prob.T
                % draw objs
                obj.hplot{t} = scatter(obj.ax, [], []);
                obj.hplot{t}.MarkerEdgeColor = color(mod(t - 1, size(color, 1)) + 1, :);
                obj.hplot{t}.MarkerFaceAlpha = 0.65;
                obj.hplot{t}.MarkerFaceColor = color(mod(t - 1, size(color, 1)) + 1, :);
                obj.hplot{t}.SizeData = 40;
            end
        elseif shared && M == 3
            % draw optimum
            s = scatter3(obj.ax, alloptimum(:, 1), alloptimum(:, 2), alloptimum(:, 3));
            s.MarkerEdgeColor = 'none';
            s.MarkerFaceAlpha = 0.65;
            s.MarkerFaceColor = [.5, .5, .5];
            s.SizeData = 3;

            for t = 1:Prob.T
                % draw objs
                obj.hplot{t} = scatter3(obj.ax, [], [], []);
                obj.hplot{t}.MarkerEdgeColor = color(mod(t - 1, size(color, 1)) + 1, :);
                obj.hplot{t}.MarkerFaceAlpha = 0.65;
                obj.hplot{t}.MarkerFaceColor = color(mod(t - 1, size(color, 1)) + 1, :);
                obj.hplot{t}.SizeData = 40;
            end
        else
            obj.hplot = repmat({{}}, 1, Prob.T);
        end
        drawnow;
    end

    function obj = update(obj, Algo, Prob, Pop)
        if ~isgraphics(obj.fig), return; end
        if ~iscell(Pop)
            Pop = MF2MP(Pop, Prob.T);
        end
        for t = 1:Prob.T
            obj.hplot{t} = updatePopulationPlot(obj.ax, obj.hplot{t}, ...
                Pop{t}, 'Obj', Prob.M(t));
        end
        title(obj.ax, [Algo.Name, ' on ', Prob.Name, ' Gen=', num2str(Algo.Gen)]);
        drawnow;
    end

    function obj = close(obj)
        if isgraphics(obj.fig), close(obj.fig); end
    end
end
end
