function [population, rank] = selectEliteSurvivors(population, offspring, epsilon)
%SELECTELITESURVIVORS Select as many survivors as parents from the joint candidate pool.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

if nargin < 3
    epsilon = 0;
end

count = length(population);
pool = [population, offspring];

violations = pool.CVs;
objectives = pool.Objs;

violations(violations <= epsilon) = 0;

[~, rank] = sortrows([violations, objectives], [1, 2]);

rank = rank(1:count);
population = pool(rank);
end
