classdef Individual
%INDIVIDUAL Value class. A population stores one individual per element.
% Decs, Objs and Cons stack rows in linear order for either orientation.
% CVs returns one scalar per row. Empty populations return [] throughout.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

properties
    Dec double % Normalized decisions, possibly padded to max(Prob.D)
    Obj double % Objective values (1xM)
    Con double % Constraint values (1xC)
    CV double % Constraint violation (1x1)
end

methods
    function value = Decs(obj)
        % Return matrix of Decision variables (NxD)
        if isempty(obj)
            value = [];
        else
            value = vertcat(obj.Dec);
        end
    end

    function value = Objs(obj)
        % Return matrix of Objective values (NxM)
        if isempty(obj)
            value = [];
        else
            value = vertcat(obj.Obj);
        end
    end

    function value = Cons(obj)
        % Return matrix of Constraint values (NxC)
        if isempty(obj)
            value = [];
        else
            value = vertcat(obj.Con);
        end
    end

    function value = CVs(obj)
        % Return vector of Constraint Violations (Nx1)
        if isempty(obj)
            value = [];
        else
            value = [obj.CV]';
        end
    end
end
end
