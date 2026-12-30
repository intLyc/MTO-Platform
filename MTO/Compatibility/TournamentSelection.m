function index = TournamentSelection(K, N, varargin)
%TOURNAMENTSELECTION Deprecated. Use selectTournamentIndices instead.
% This 1.x entry point will be removed in a future release.
% See also selectTournamentIndices.
index = selectTournamentIndices(K, N, varargin{:});
end
