classdef C2TOP_Case2_P5 < Problem
    % <Multi-task> <Single-objective> <Competitive>

    methods
        function Prob = C2TOP_Case2_P5(varargin)
            Prob = Prob@Problem(varargin);
            Prob.maxFE = 1000 * 100 * 2;
        end

        function setTasks(Prob)
            assignBenchmarkTasks(Prob, benchmark_CEC17_MTSO_Competitive(5, 2));
        end
    end
end
