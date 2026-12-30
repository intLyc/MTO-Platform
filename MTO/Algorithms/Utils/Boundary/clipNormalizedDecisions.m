function decisions = clipNormalizedDecisions(decisions, problem)
%CLIPNORMALIZEDDECISIONS Return real decisions, clipping to [0,1] unless the problem is unbounded.
% Omitting the problem always clips the decisions.

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

decisions = real(decisions);
if nargin < 2 || problem.Bounded
    decisions = max(0, min(1, decisions));
end
end
