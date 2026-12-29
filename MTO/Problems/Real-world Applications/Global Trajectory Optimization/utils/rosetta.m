function [Objs, Con] = rosetta(t)
problem=load(fullfile(fileparts(mfilename('fullpath')), '..', 'data', 'rosetta.mat'));
Con = zeros(size(t, 1), 1);
NP = size(t,1);
for i = 1 : NP
    Objs(i,:) = mga_dsm(t(i,:),problem.MGADSMproblem);
end