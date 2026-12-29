function problem = Application()
%APPLICATION Example factory for a project outside MToP.
%   Add MTO/CommandLine and this folder, then call mto_solve('MFEA',Application()).
tasks(1).Fnc = @(X) sum((X-0.5).^2,2);
tasks(1).Lb = zeros(1,3);
tasks(1).Ub = ones(1,3);
tasks(2).Fnc = @(X) sum((X+0.5).^2,2);
tasks(2).Lb = -ones(1,6);
tasks(2).Ub = ones(1,6);
tasks(2).Constraint = @(X) sum(X,2) - 1;
problem = mto_problem(tasks,'Name','Application','Version','1','N',16,'maxFE',384);
end
