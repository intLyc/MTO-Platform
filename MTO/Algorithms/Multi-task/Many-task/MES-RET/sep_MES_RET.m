classdef sep_MES_RET < Algorithm
% <Multi-task/Many-task> <Single-objective> <None/Constrained> <Year: 2026>

%------------------------------- Reference --------------------------------
% @InProceedings{Li2026MES-RET,
%   author    = {Li, Yanchi and Liu, Jiao and Gong, Wenyin and Gu, Qiong and Zhao, Yue and Ong, Yew-Soon},
%   booktitle = {Proceedings of the 43rd International Conference on Machine Learning},
%   title     = {Breaking Multi-Task Curse: Reward-Weighted Evolution for Black-Box Many-Task Optimization},
%   year      = {2026},
%   volume    = {306},
%   pages     = {68403--68429},
%   series    = {Proceedings of Machine Learning Research},
%   publisher = {PMLR},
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
    sigma0 = 0.3
    tau = 1
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'sigma0', num2str(Algo.sigma0), ...
                'tau', num2str(Algo.tau)};
    end

    function Algo = setParameter(Algo, Parameter)
        Algo.sigma0 = str2double(Parameter{1});
        Algo.tau = str2double(Parameter{2});
    end

    function run(Algo, Prob)
        runMESRET(Algo, Prob);
    end

    function RewardFit = ComputeRewardFit(Algo, Prob, CMA)
        RewardFit = computeMESFitnessReward(Prob.T, CMA);
    end

    function RewardDiv = ComputeRewardDiv(Algo, Prob, CMA)
        % RewardDiv: Reward for diversity
        % Normalized trace of covariance matrix
        for t = 1:Prob.T
            if CMA.StopFlag(t)
                diversity(t) = 0;
                continue;
            end
            sigma = CMA.PreviousPara{t}.sigma;
            traceC = sum(CMA.PreviousPara{t}.std.^2);
            diversity(t) = sigma * traceC / CMA.n{t};
            sigma = CMA.sigma{t};
            traceC = sum(CMA.C{t});
            diversity(t) = diversity(t) + sigma * traceC / CMA.n{t};
        end
        diversity = (diversity - min(diversity)) / (max(diversity) - min(diversity) +1e-12);
        sumDiv = sum(diversity);
        if sumDiv < 1e-12
            RewardDiv = ones(1, Prob.T) / Prob.T;
        else
            RewardDiv = diversity / sumDiv;
        end
        if any(isnan(RewardDiv))
            RewardDiv = ones(1, Prob.T) / Prob.T;
        end
    end

    function CMA = SamplingAndTransfer(Algo, Prob, CMA, t)
        % Sample new solutions (Standard Sampling for all dims)
        for i = 1:CMA.lambda{t}
            CMA.sample{t}(i).Dec = CMA.mDec{t} + CMA.sigma{t} * (sqrt(CMA.C{t}) .* randn(CMA.n{t}, 1))';
        end

        % Knowledge transfer
        if Algo.tau > 0 && Algo.Gen > 2
            if Algo.tau >= 1, tr_num = round(Algo.tau);
            elseif rand() < Algo.tau, tr_num = 1;
            else tr_num = 0;
            end

            eff_dim = CMA.n{t};
            % Mean: Mean decision variable sampling
            m = CMA.agg_mdec(1:CMA.n{t});
            if any(isnan(m)), m = CMA.mDec{t}; end
            % Calculate the average step size in the effective dimension
            decs = CMA.sample{t}.Decs;
            mStep_partial = mean(sqrt(sum((decs(:, 1:eff_dim) - CMA.mDec{t}(1:eff_dim)).^2, 2)));
            % Generate tr_num samples toward the mean in the effective dimension
            for i = 1:tr_num
                u = m(1:eff_dim) - CMA.mDec{t}(1:eff_dim) + CMA.sigma{t} * (sqrt(max(0, CMA.C{t}(1:eff_dim))) .* randn(eff_dim, 1))';
                u_norm = norm(u);
                if u_norm > 1e-12
                    CMA.sample{t}(i).Dec(1:eff_dim) = CMA.mDec{t}(1:eff_dim) + u / u_norm * mStep_partial;
                else
                    CMA.sample{t}(i).Dec(1:eff_dim) = CMA.mDec{t}(1:eff_dim);
                end
            end

            % Covariance: Distribution variation sampling
            v = CMA.agg_sigma_ratio .* CMA.agg_std_ratio(1:CMA.n{t});
            if any(isnan(v)), v = ones(1, CMA.n{t}); end
            if CMA.n{t} > eff_dim
                v(eff_dim + 1:end) = 1;
            end
            % Generate samples using the transferred variance information
            for i = tr_num + 1:tr_num * 2
                u = v .* CMA.sigma{t} .* sqrt(max(0, CMA.C{t}))' .* randn(1, CMA.n{t});
                CMA.sample{t}(i).Dec = CMA.mDec{t} + u;
            end
        end

        [CMA.sample{t}, CMA.rank{t}] = Algo.EvaluationAndSort(CMA.sample{t}, Prob, t, CMA.cv_max{t});
        % Update the global best solution
        if ~isempty(CMA.gBest{t}) && (Algo.Best{t}.CV < CMA.gBest{t}.CV || ...
                (Algo.Best{t}.CV == CMA.gBest{t}.CV && Algo.Best{t}.Obj < CMA.gBest{t}.Obj))
            CMA.gBest{t} = Algo.Best{t};
        end
    end

    function CMA = InitCMA(Algo, Prob, lambda)
        % Initialize CMA-ES parameters for T tasks
        for t = 1:Prob.T
            CMA.n{t} = Prob.D(t); % dimension
            % temp_n = min(10000, CMA.n{t});
            temp_n = CMA.n{t};
            CMA.lambda{t} = lambda; % sample points number
            CMA.mu{t} = round(CMA.lambda{t} / 2); % effective solutions number
            CMA.weights{t} = log(CMA.mu{t} + 0.5) - log(1:CMA.mu{t});
            CMA.weights{t} = CMA.weights{t} ./ sum(CMA.weights{t}); % weights
            CMA.mueff{t} = 1 / sum(CMA.weights{t}.^2); % variance effective selection mass
            % expectation of the Euclidean norm of a N(0,I) distributed random vector
            CMA.chiN{t} = sqrt(CMA.n{t}) * (1 - 1 / (4 * CMA.n{t}) + 1 / (21 * CMA.n{t}^2));
            CMA.hth{t} = (1.4 + 2 / (CMA.n{t} + 1)) * CMA.chiN{t};
            % Step size control parameters
            CMA.cs{t} = (CMA.mueff{t} + 2) / (temp_n + CMA.mueff{t} + 3);
            CMA.damps{t} = 1 + CMA.cs{t} + 2 * max(sqrt((CMA.mueff{t} - 1) / (temp_n + 1)) - 1, 0);
            % Covariance update parameters
            CMA.cc{t} = 4 / (4 + temp_n);
            CMA.ccov{t} = (1 / CMA.mueff{t}) * (2 / (temp_n + sqrt(2))^2) + (1 - 1 / CMA.mueff{t}) * min(1, (2 * CMA.mueff{t} - 1) / ((temp_n + 2)^2 + CMA.mueff{t}));
            CMA.ccov{t} = (temp_n + 2) / 3 * CMA.ccov{t};
            % Initialization
            CMA.mDec{t} = initESMean(Prob, t);
            Algo.Mean{t} = CMA.mDec{t};
            CMA.ps{t} = zeros(CMA.n{t}, 1);
            CMA.pc{t} = zeros(CMA.n{t}, 1);
            CMA.C{t} = ones(CMA.n{t}, 1);
            CMA.sigma{t} = Algo.sigma0 * initESSigmaScale(Prob, t);
            for i = 1:CMA.lambda{t}
                CMA.sample{t}(i) = Individual();
            end
            CMA.PreviousPara{t} = [];
            CMA.obj_init{t} = 0;
            CMA.cv_init{t} = 0;
            CMA.cv_max{t} = 0;
        end

        CMA = initializeMESPopulation(Algo, Prob, CMA);
    end

    function CMA = ParameterUpdate(Algo, Prob, CMA, t)
        % Update CMA parameters
        % Update mean decision variables
        oldDec = CMA.mDec{t};
        rankDecs = CMA.sample{t}(CMA.rank{t}(1:CMA.mu{t})).Decs;
        rankDecs = rankDecs(:, 1:CMA.n{t});
        CMA.mDec{t} = CMA.weights{t} * rankDecs;
        Algo.Mean{t} = CMA.mDec{t};
        % Update evolution paths
        CMA.ps{t} = (1 - CMA.cs{t}) * CMA.ps{t} + sqrt(CMA.cs{t} * (2 - CMA.cs{t}) * CMA.mueff{t}) * (CMA.mDec{t} - oldDec)' ./ sqrt(max(0, CMA.C{t})) / CMA.sigma{t};
        hsig = norm(CMA.ps{t}) / sqrt(1 - (1 - CMA.cs{t})^(2 * (ceil((Algo.FE - CMA.lambda{t} * (t - 1)) / (CMA.lambda{t} * Prob.T)) + 1))) < CMA.hth{t};
        CMA.pc{t} = (1 - CMA.cc{t}) * CMA.pc{t} + hsig * sqrt(CMA.cc{t} * (2 - CMA.cc{t}) * CMA.mueff{t}) * (CMA.mDec{t} - oldDec)' / CMA.sigma{t};
        % Update covariance matrix
        artmp = (rankDecs - repmat(oldDec, CMA.mu{t}, 1))' / CMA.sigma{t};
        delta = (1 - hsig) * CMA.cc{t} * (2 - CMA.cc{t});
        CMA.C{t} = (1 - CMA.ccov{t}) * CMA.C{t} + (CMA.ccov{t} / CMA.mueff{t}) * (CMA.pc{t}.^2 + delta * CMA.C{t}) + CMA.ccov{t} * (1 - 1 / CMA.mueff{t}) * artmp.^2 * CMA.weights{t}';
        % Update step size
        CMA.sigma{t} = CMA.sigma{t} * exp(CMA.cs{t} / CMA.damps{t} * (norm(CMA.ps{t}) / CMA.chiN{t} - 1));

        if ~isempty(CMA.PreviousPara{t})
            CMA.sigma_ratio(t) = CMA.sigma{t} / CMA.PreviousPara{t}.sigma;
            CMA.std_ratio(t, 1:CMA.n{t}) = sqrt(max(0, CMA.C{t}))' ./ CMA.PreviousPara{t}.std;
            CMA.mdec_matrix(t, 1:CMA.n{t}) = CMA.mDec{t};
        end
    end

    function Para = SavePara(Algo, CMA, t)
        % Save parameters for the next generation
        Para = struct();
        Para.std = sqrt(max(0, CMA.C{t}))';
        Para.sigma = CMA.sigma{t};
        bestObj = CMA.gBest{t}.Obj;
        bestCV = CMA.gBest{t}.CV;
        Para.fitness = [bestCV; bestObj];
    end

    function CMA = CheckStop(Algo, Prob, CMA)
        % Check stopping criteria (sigma * max(pc, std) < 1e-12)
        for t = 1:Prob.T
            if CMA.StopFlag(t), continue; end % Skip the task that has stopped
            if all(CMA.sigma{t} * (max(abs(CMA.pc{t}), sqrt(max(0, CMA.C{t})))) < 1e-12)
                CMA.StopFlag(t) = true;
            end
        end
        % If all tasks stop, reset distribution (same as sep-CMA-ES)
        if all(CMA.StopFlag)
            for t = 1:Prob.T
                CMA.StopFlag(t) = false;
                CMA.C{t} = ones(CMA.n{t}, 1);
            end
        end
    end

    function [sample, rank] = EvaluationAndSort(Algo, sample, Prob, t, cv_max)
        [sample, rank] = evaluateAndRankMESSamples(Algo, sample, Prob, t, cv_max);
    end
end
end
