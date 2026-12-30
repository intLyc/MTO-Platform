classdef BoKTDE < Algorithm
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
    F = 0.5
    CR = 0.7
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'Sigma: Decay rate', num2str(Algo.Sigma), ...
            'F: Scale factor', num2str(Algo.F), ...
            'CR: Crossover rate', num2str(Algo.CR)};
    end

    function setParameter(Algo, Parameter)
        Algo.Sigma = str2double(Parameter{1});
        Algo.F = str2double(Parameter{2});
        Algo.CR = str2double(Parameter{3});
    end

    function run(Algo, Prob)
        runBoKTEvolution(Algo, Prob, @createDETrial);
    end
end
end

function trial = createDETrial(algorithm, target, index, sourcePool)
% Use a local donor or guide a pooled donor towards the target's best.
transfer = ~isempty(sourcePool);
if transfer
    pool = sourcePool;
else
    pool = target.decisions;
end

% Redraw the entire triple on a collision to preserve the random stream.
count = size(pool, 1);
r1 = randi(count);
r2 = randi(count);
r3 = randi(count);
while r1 == r2 || r1 == r3 || r2 == r3
    r1 = randi(count);
    r2 = randi(count);
    r3 = randi(count);
end
x1 = pool(r1, :);
x2 = pool(r2, :);
x3 = pool(r3, :);
trial = target.decisions(index, :);
forced = randi(target.dimension);
if transfer
    donor = x1 + algorithm.F * (target.best - x1) + algorithm.F * (x2 - x3);
else
    donor = x1 + algorithm.F * (x2 - x3);
end
% The forced coordinate still consumes a crossover draw.
for d = 1:target.dimension
    if rand() < algorithm.CR || d == forced
        trial(d) = donor(d);
    end
end
end
