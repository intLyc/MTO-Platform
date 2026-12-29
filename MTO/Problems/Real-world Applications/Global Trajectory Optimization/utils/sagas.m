function [Objs, Con] = sagas(t)
problem=load(fullfile(fileparts(mfilename('fullpath')), '..', 'data', 'sagas.mat'));
Con = zeros(size(t, 1), 1);
NP = size(t,1);
for i = 1 : NP
	Objs(i,:) = mga_dsm(t(i,:),problem.MGADSMproblem);
end
