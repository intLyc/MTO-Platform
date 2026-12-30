classdef OpenAI_ES < Algorithm
% <Single-task> <Single-objective> <None/Constrained> <Year: 2017>

%------------------------------- Reference --------------------------------
% @Misc{Salimans2017OpenAI-ES,
%   title         = {Evolution Strategies as a Scalable Alternative to Reinforcement Learning},
%   author        = {Tim Salimans and Jonathan Ho and Xi Chen and Szymon Sidor and Ilya Sutskever},
%   year          = {2017},
%   archiveprefix = {arXiv},
%   eprint        = {1703.03864},
%   primaryclass  = {stat.ML},
% }
%--------------------------------------------------------------------------

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"
%--------------------------------------------------------------------------

properties (SetAccess = public)
    sigma = 0.3 % Initial step size
    sigma_decay = 0.2 % Decay rate for sigma
    lr = 0.01 % Learning rate
    lr_decay = 0.1 % Decay rate for learning rate
    beta1 = 0.9 % Exponential decay rate for the first moment estimates
    beta2 = 0.999 % Exponential decay rate for the second moment estimates
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'sigma', num2str(Algo.sigma), ...
                'sigma decay', num2str(Algo.sigma_decay), ...
                'learning rate', num2str(Algo.lr), ...
                'lr decay', num2str(Algo.lr_decay), ...
                'beta1', num2str(Algo.beta1), ...
                'beta2', num2str(Algo.beta2)};
    end

    function Algo = setParameter(Algo, Parameter)
        Algo.sigma = str2double(Parameter{1});
        Algo.sigma_decay = str2double(Parameter{2});
        Algo.lr = str2double(Parameter{3});
        Algo.lr_decay = str2double(Parameter{4});
        Algo.beta1 = str2double(Parameter{5});
        Algo.beta2 = str2double(Parameter{6});
    end

    function run(Algo, Prob)
        if mod(Prob.N, 2) ~= 0
            N = Prob.N + 1;
        else
            N = Prob.N;
        end

        for t = 1:Prob.T
            % Initialize x in [0, 1]
            x{t} = initESMean(Prob, t)';
            Algo.Mean{t} = x{t}';

            % Adam: Initialize 1st moment vector (m) and 2nd moment vector (v)
            m{t} = zeros(Prob.D(t), 1);
            v{t} = zeros(Prob.D(t), 1);

            sample{t}(1:N) = Individual();
            sigma{t} = Algo.sigma * initESSigmaScale(Prob, t);
        end

        while Algo.notTerminated(Prob, sample)
            % ---- Decay sigma and learning rate ----
            progress = Algo.FE / Prob.maxFE;
            sigma_decay_factor = Algo.sigma_decay^progress;
            lr_decay_factor = Algo.lr_decay^progress;
            current_lr = Algo.lr * lr_decay_factor;

            for t = 1:Prob.T
                current_sigma = sigma{t} * sigma_decay_factor;
                % ---- Sampling ----
                Z = randn(Prob.D(t), N);

                % Add noise in normalized space
                X = repmat(x{t}, 1, N) + current_sigma * Z;

                % ---- Decode samples ----
                for i = 1:N
                    sample{t}(i).Dec = X(:, i)';
                end

                % ---- Evaluate fitness ----
                sample{t} = Algo.Evaluation(sample{t}, Prob, t);

                % ---- Centered rank shaping ----
                sortedIdx = RankWithBoundaryHandling(sample{t}, Prob);
                ranks = zeros(1, N);
                ranks(sortedIdx) = N - 1:-1:0; % Minimizing fitness
                shaped = ranks / (N - 1) - 0.5;

                % ---- Gradient estimation ----
                % Note: As sigma decreases, this raw gradient magnitude increases.
                % Adam will handle this scaling automatically.
                grad = (Z * shaped') / (N * current_sigma);

                % ---- Adam Optimizer Update ----
                % 1. Update biased first moment estimate
                m{t} = Algo.beta1 * m{t} + (1 - Algo.beta1) * grad;

                % 2. Update biased second raw moment estimate
                v{t} = Algo.beta2 * v{t} + (1 - Algo.beta2) * (grad.^2);

                % 3. Compute bias-corrected first moment estimate
                m_hat = m{t} / (1 - Algo.beta1^Algo.Gen);

                % 4. Compute bias-corrected second raw moment estimate
                v_hat = v{t} / (1 - Algo.beta2^Algo.Gen);

                % 5. Update parameters
                % Using '+' because 'grad' points to higher fitness rank
                x{t} = x{t} + current_lr * m_hat ./ (sqrt(v_hat) +1e-8);
                if Prob.Bounded
                    x{t} = clipNormalizedDecisions(x{t}, Prob);
                end
                Algo.Mean{t} = x{t}';
            end
        end
    end
end
end
