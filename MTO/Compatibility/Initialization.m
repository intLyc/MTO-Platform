function population = Initialization(Algo, Prob, Individual_Class, N)
%INITIALIZATION Deprecated. Use initializePopulations instead.
% This 1.x entry point will be removed in a future release.
% See also initializePopulations.
if nargin < 4
    population = initializePopulations(Algo, Prob, Individual_Class);
else
    population = initializePopulations(Algo, Prob, Individual_Class, N);
end
end
