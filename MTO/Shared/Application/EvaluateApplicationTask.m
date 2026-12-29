function [F,C] = EvaluateApplicationTask(X, objective, constraint, m, vectorized)
%EVALUATEAPPLICATIONTASK Real decision rows in, objective and inequality rows out.
n = size(X,1);
if n == 0
    F = zeros(0,m);
    C = zeros(0,1);
elseif vectorized
    [F,C] = evaluate(X,objective,constraint,m);
else
    F = zeros(n,m);
    for i = 1:n
        [f,c] = evaluate(X(i,:),objective,constraint,m);
        if i == 1, C = zeros(n,numel(c)); end
        if numel(c) ~= size(C,2)
            error('MToP:ConstraintShape','All samples must return the same number of constraints.');
        end
        F(i,:) = f;
        C(i,:) = c;
    end
end
end

function [F,C] = evaluate(X,objective,constraint,m)
n = size(X,1);
F = objective(X);
if ~isnumeric(F) || ~isreal(F) || ~isequal(size(F),[n,m]) || any(isnan(F),'all')
    error('MToP:ObjectiveShape','Objective must return a real %d-by-%d array without NaN.',n,m);
end
if isempty(constraint)
    C = zeros(n,1);
else
    C = constraint(X);
    if ~isnumeric(C) || ~isreal(C) || ~ismatrix(C) || size(C,1) ~= n || isempty(C) || any(isnan(C),'all')
        error('MToP:ConstraintShape','Constraints must return %d real rows without NaN. Feasible means C <= 0.',n);
    end
end
F = double(F);
C = double(C);
end
