function [lb, ub] = mto_bounds(problem, task)
%MTO_BOUNDS Return real-space bounds for one task (default 1).
if nargin < 2, task = 1; end
if ~isa(problem,'Problem'), error('MToP:Problem','Use a Problem object from mto_problem.'); end
validateattributes(task,{'numeric'},{'scalar','integer','>=',1,'<=',problem.T});
lb = problem.Lb{task};
ub = problem.Ub{task};
end
