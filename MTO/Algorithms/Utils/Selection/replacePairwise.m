function [population, replace] = replacePairwise(population, offspring, epsilon)
%REPLACEPAIRWISE Replace each parent if its paired offspring wins the feasibility comparison.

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

parentObj = population.Objs;
parentCV = population.CVs;
childObj = offspring.Objs;
childCV = offspring.CVs;

% Apply epsilon constraint handling
parentCV(parentCV <= epsilon) = 0;
childCV(childCV <= epsilon) = 0;

% Selection
becomesFeasible = (childCV == 0) & (parentCV > 0);
lessViolation = (parentCV > 0) & (childCV > 0) & (childCV <= parentCV);
betterFeasible = (parentCV == 0) & (childCV == 0) & (childObj <= parentObj);
replace = becomesFeasible | lessViolation | betterFeasible;
population(replace) = offspring(replace);
end
