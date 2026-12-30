classdef BoKTGA < Algorithm
% <Many-task> <Single-objective> <None> <Year: 2023>

% Provided by Jiang, Yi

%------------------------------- Reference --------------------------------
% @Article{Jiang2023BoKT,
%   author   = {Jiang, Yi and Zhan, Zhi-Hui and Tan, Kay Chen and Zhang, Jun},
%   journal  = {IEEE Transactions on Evolutionary Computation},
%   title    = {A Bi-Objective Knowledge Transfer Framework for Evolutionary Many-Task Optimization},
%   year     = {2023},
%   pages    = {1514-1528},
%   doi      = {10.1109/TEVC.2022.3210783},
%   volume  = {27},
%   number  = {5},
% }
%--------------------------------------------------------------------------

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

properties (SetAccess = public)
    Sigma = 0.9
    MuC = 2
    MuM = 5
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'Sigma: Decay rate', num2str(Algo.Sigma), ...
            'MuC: Simulated Binary Crossover', num2str(Algo.MuC), ...
            'MuM: Polynomial Mutation', num2str(Algo.MuM)};
    end

    function setParameter(Algo, Parameter)
        Algo.Sigma = str2double(Parameter{1});
        Algo.MuC = str2double(Parameter{2});
        Algo.MuM = str2double(Parameter{3});
    end

    function run(Algo, Prob)
        runBoKTEvolution(Algo, Prob, @createGATrial);
    end
end
end

function trial = createGATrial(algorithm, target, index, sourcePool)
if isempty(sourcePool)
    % Local mating redraws both parents if their indices coincide.
    r1 = randi(target.count);
    r2 = randi(target.count);
    while r1 == r2
        r1 = randi(target.count);
        r2 = randi(target.count);
    end
    parent1 = target.decisions(r1, :);
    parent2 = target.decisions(r2, :);
else
    % Transfer pairs the current individual with a draw from the joint pool.
    r2 = randi(size(sourcePool, 1));
    parent1 = target.decisions(index, :);
    parent2 = sourcePool(r2, :);
end
[child1, child2] = simulatedBinaryCrossover(parent1, parent2, algorithm.MuC);
child1 = polynomialMutation(child1, algorithm.MuM);
child2 = polynomialMutation(child2, algorithm.MuM);
if rand() < 0.5
    trial = child1;
else
    trial = child2;
end
end
