function seeds = ExperimentSeeds(first, reps)
%EXPERIMENTSEEDS Validate the full sequence before starting any repetition.
validateattributes(first, {'numeric'}, {'real','scalar','integer','nonnegative','finite'}, '', 'GlobalSeed');
validateattributes(reps, {'numeric'}, {'real','scalar','integer','positive','finite'}, '', 'Reps');
first = double(first);
reps = double(reps);
if first + reps - 1 > 2^32 - 1
    error('MToP:SeedRange', 'Each seed must be between 0 and 2^32-1.');
end
% Validation alone should not allocate a potentially large sequence.
if nargout, seeds = first + (0:reps-1); end
end
