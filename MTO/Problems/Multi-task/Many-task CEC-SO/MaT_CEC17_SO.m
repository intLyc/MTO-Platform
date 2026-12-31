classdef MaT_CEC17_SO < Problem
% <Many-task> <Single-objective> <None>

%------------------------------- Copyright --------------------------------
% Copyright (c) 2022 Yanchi Li. You are free to use the MTO-Platform for
% research purposes. All publications which use this platform or any code
% in the platform should acknowledge the use of "MTO-Platform" and cite
% or footnote "https://github.com/intLyc/MTO-Platform"
%--------------------------------------------------------------------------

methods
    function Prob = MaT_CEC17_SO(varargin)
        Prob = Prob@Problem(varargin);
        Prob.maxFE = 3000 * 50 * 29;
    end

    function setTasks(Prob)
        % Keep the original function order within each dimension.
        tasks = cell(1, 29 * 3);
        k = 0;
        for dim = [10, 30, 50]
            for index = 1:29
                k = k + 1;
                tasks{k} = benchmark_CEC17_SO(index, dim);
            end
        end
        assignBenchmarkTasks(Prob, [tasks{:}]);
    end
end
end
