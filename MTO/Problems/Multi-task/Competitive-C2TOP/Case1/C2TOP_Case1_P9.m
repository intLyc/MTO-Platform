classdef C2TOP_Case1_P9 < Problem
    % <Multi-task> <Single-objective> <Competitive>

    methods
        function Prob = C2TOP_Case1_P9(varargin)
            Prob = Prob@Problem(varargin);
            Prob.maxFE = 1000 * 100 * 2;
        end

        function setTasks(Prob)
            assignBenchmarkTasks(Prob, benchmark_CEC17_MTSO_Competitive(9, 1));
        end
    end
end
