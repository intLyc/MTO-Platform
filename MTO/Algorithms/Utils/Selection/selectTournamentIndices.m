function index = selectTournamentIndices(K, N, varargin)
%SELECTTOURNAMENTINDICES Return the indices of N winners of K-way tournaments.
% Adapted from PlatEMO(https://github.com/BIMK/PlatEMO).

%selectTournamentIndices - Tournament selection.
%
%   P = selectTournamentIndices(K,N,fitness1,fitness2,...) returns the indices
%   of N solutions by K-tournament selection based on their fitness values.
%   In each selection, the candidate having the minimum fitness1 value will
%   be selected; if multiple candidates have the same minimum value of
%   fitness1, then the one with the smallest fitness2 value is selected,
%   and so on.
%
%   Example:
%       P = selectTournamentIndices(2,100,FrontNo)

%------------------------------- Copyright --------------------------------
% Copyright (c) 2022 BIMK Group. You are free to use the PlatEMO for
% research purposes. All publications which use this platform or any code
% in the platform should acknowledge the use of "PlatEMO" and reference "Ye
% Tian, Ran Cheng, Xingyi Zhang, and Yaochu Jin, PlatEMO: A MATLAB platform
% for evolutionary multi-objective optimization [educational forum], IEEE
% Computational Intelligence Magazine, 2017, 12(4): 73-87".
%--------------------------------------------------------------------------

varargin = cellfun(@(S)reshape(S, [], 1), varargin, 'UniformOutput', false);
[fitness, ~, group] = unique([varargin{:}], 'rows');
[~, rank] = sortrows(fitness);
[~, rank] = sort(rank);
candidates = randi(length(varargin{1}), K, N);
[~, best] = min(rank(group(candidates)), [], 1);
index = candidates(best + (0:N - 1) * K);
end
