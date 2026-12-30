function population = initializePopulations(algorithm, problem, individualClass, count)
%INITIALIZEPOPULATIONS Create and evaluate one population per task, consuming the corresponding FE.
% Rows use the maximum task dimension. Evaluation dispatches to the algorithm.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

if nargin < 4
    count = problem.N;
end

population = cell(1, problem.T);
dimension = max(problem.D);

for t = 1:problem.T
    % Generate Random Population
    decisions = rand(count, dimension); % Decision variables in [0,1]
    current(1, count) = individualClass();
    rows = num2cell(decisions, 2);
    [current.Dec] = deal(rows{:});

    % Evaluate Initial Population
    population{t} = algorithm.Evaluation(current, problem, t);
end
end
