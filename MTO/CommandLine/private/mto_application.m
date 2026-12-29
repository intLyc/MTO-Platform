function problem = mto_application(registry, name)
% The caller explicitly supplies trusted factories. JSON supplies only a key.
mustBeTextScalar(name);
name = char(name);
if ~isstruct(registry) || ~isscalar(registry) || ~isfield(registry,name)
    error('MToP:ApplicationRequired','Register application "%s" in the MATLAB caller.',name);
end
problem = registry.(name);
if isa(problem,'function_handle'), problem = problem(); end
if ~isa(problem,'FunctionProblem') || ~isscalar(problem) || ~strcmp(problem.Name,name)
    error('MToP:Application','Factory %s must return an mto_problem with the same name.',name);
end
end
