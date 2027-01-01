classdef MO_EMaTO_MKT < Algorithm
% <Many-task> <Multi-objective> <None> <Year: 2022>

%------------------------------- Reference --------------------------------
% @Article{Liang2022EMaTO-MKT,
%   title      = {Evolutionary Many-Task Optimization Based on Multi-Source Knowledge Transfer},
%   author     = {Liang, Zhengping and Xu, Xiuju and Liu, Ling and Tu, Yaofeng and Zhu, Zexuan},
%   journal    = {IEEE Transactions on Evolutionary Computation},
%   year       = {2022},
%   number     = {2},
%   pages      = {319-333},
%   volume     = {26},
%   doi        = {10.1109/TEVC.2021.3101697},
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
    MuC = 20
    MuM = 15
    AMP0 = 0.9
    Sigma = 1
    K = 10
    KTN = 5
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'MuC: Simulated Binary Crossover', num2str(Algo.MuC), ...
                'MuM: Polynomial Mutation', num2str(Algo.MuM), ...
                'AMP0: Initial AMP', num2str(Algo.AMP0), ...
                'Sigma', num2str(Algo.Sigma), ...
                'K: Cluster Num', num2str(Algo.K), ...
                'KTN: Knowledge Transfer Tasks Num', num2str(Algo.KTN)};
    end

    function Algo = setParameter(Algo, Parameter)
        i = 1;
        Algo.MuC = str2double(Parameter{i}); i = i + 1;
        Algo.MuM = str2double(Parameter{i}); i = i + 1;
        Algo.AMP0 = str2double(Parameter{i}); i = i + 1;
        Algo.Sigma = str2double(Parameter{i}); i = i + 1;
        Algo.K = str2double(Parameter{i}); i = i + 1;
        Algo.KTN = str2double(Parameter{i}); i = i + 1;
    end

    function run(Algo, Prob)
        % Initialization
        population = initializePopulations(Algo, Prob, Individual_MKT);
        for t = 1:Prob.T
            rank = NSGA2Sort(population{t});
            population{t} = population{t}(rank);
        end

        % Adaptive mating uses only the three latest objective summaries.
        recent = zeros(3, Prob.T);
        while Algo.notTerminated(Prob, population)
            recent(3:-1:2, :) = recent(2:-1:1, :);
            for t = 1:Prob.T
                recent(1, t) = mean(sqrt(sum(Algo.Result(t, end).Obj.^2, 2)));
            end
            if Algo.Gen < 4
                AMP(1:Prob.T) = Algo.AMP0;
            else
                for t = 1:Prob.T
                    x1 = recent(1, t);
                    x2 = recent(2, t);
                    x3 = recent(3, t);
                    temp1 = x2 - x1;
                    temp2 = x3 - x2;
                    AMP(t) = temp1 ./ (temp1 + temp2);
                end
                AMP(isnan(AMP)) = Algo.AMP0;
            end

            % Calculate MMD
            difference = inf .* ones(Prob.T);
            for t = 1:Prob.T - 1
                for k = t + 1:Prob.T
                    difference(t, k) = Algo.mmd(population{t}.Decs', population{k}.Decs', Algo.Sigma);
                    difference(k, t) = difference(t, k);
                end
            end

            % Clustering in LEKT
            [cluster_model, population] = Algo.LEKT(population, Prob.T, difference);

            % Generation
            offspring = Algo.Generation(population, AMP, cluster_model);

            for t = 1:Prob.T
                % Evaluation
                offspring{t} = Algo.Evaluation(offspring{t}, Prob, t);
                population{t} = [population{t}, offspring{t}];
                rank = NSGA2Sort(population{t});
                population{t} = population{t}(rank(1:Prob.N));
            end
        end
    end

    function offspring = Generation(Algo, population, AMP, cluster_model)
        for t = 1:length(population)
            indorder = randperm(length(population{t}));
            count = 1;
            for i = 1:ceil(length(population{t}) / 2)
                p1 = indorder(i);
                p2 = indorder(i + fix(length(population{t}) / 2));
                offspring{t}(count) = population{t}(p1);
                offspring{t}(count + 1) = population{t}(p2);

                if rand() < AMP(t)
                    [offspring{t}(count).Dec, offspring{t}(count + 1).Dec] = simulatedBinaryCrossover(population{t}(p1).Dec, population{t}(p2).Dec, Algo.MuC);
                    offspring{t}(count).Dec = polynomialMutation(offspring{t}(count).Dec, Algo.MuM);
                    offspring{t}(count + 1).Dec = polynomialMutation(offspring{t}(count + 1).Dec, Algo.MuM);
                else
                    % Knowledge Tansfer
                    current_mean = cluster_model(t).Nich_mean(population{t}(p1).ClusterNum, :);
                    current_std = cluster_model(t).Nich_std(population{t}(p1).ClusterNum, :);
                    offspring{t}(count).Dec = normrnd(current_mean, current_std);
                    offspring{t}(count + 1).Dec = normrnd(current_mean, current_std);
                end

                for x = count:count + 1
                    offspring{t}(x).Dec = clipNormalizedDecisions(offspring{t}(x).Dec);
                end
                count = count + 2;
            end
        end
    end

    function [clusterModel, population] = LEKT(Algo, population, task_num, difference)
        clusterModel = struct;
        K = Algo.K; %cluster numbers
        knowledge_task_num = min(Algo.KTN, task_num); %number of tasks involved in knowledge transfer
        TempPopulation = population;
        dim = length(TempPopulation{1}(1).Dec);
        for i = 1:task_num
            clusterModel(i).Nich_mean = zeros(K, dim);
            clusterModel(i).Nich_std = zeros(K, dim);
            Subpop = TempPopulation{i};
            SubpopRnvec = Subpop.Decs;
            temp_difference = difference(i, :);
            [~, index] = sort(temp_difference);
            %--------------Generate clusters by k-means--------------------------
            for j = 1:knowledge_task_num
                Selected_population = population{index(j)};
                SubpopRnvec = [SubpopRnvec; Selected_population.Decs];
            end
            [idx, ~] = kmeans(SubpopRnvec, K, 'Distance', 'cityblock', 'MaxIter', 30);
            for ii = 1:length(Subpop)
                Subpop(ii).ClusterNum = idx(ii);
            end
            population{i} = Subpop;
            %Generate mean and std for each cluster
            for k = 1:K
                % Keep one value per decision variable for singleton clusters.
                k_th_clu = SubpopRnvec(idx == k, :);
                k_th_clu_Mean = mean(k_th_clu, 1);
                k_th_clu_Std = std(k_th_clu, 0, 1);
                clusterModel(i).Nich_mean(k, :) = k_th_clu_Mean;
                clusterModel(i).Nich_std(k, :) = k_th_clu_Std;
            end
        end
    end

    function mmd_XY = mmd(Algo, X, Y, Sigma)
        % Author：kailugaji
        % Maximum Mean Discrepancy 最大均值差异 越小说明X与Y越相似
        % X与Y数据维度必须一致, X, Y为无标签数据，源域数据，目标域数据
        % mmd_XY=mmd(X, Y, 4)
        % Sigma is kernel size, 高斯核的sigma
        [N_X, ~] = size(X);
        [N_Y, ~] = size(Y);
        K = Algo.rbf_dot(X, X, Sigma); %N_X*N_X
        L = Algo.rbf_dot(Y, Y, Sigma); %N_Y*N_Y
        KL = Algo.rbf_dot(X, Y, Sigma); %N_X*N_Y
        c_K = 1 / (N_X^2);
        c_L = 1 / (N_Y^2);
        c_KL = 2 / (N_X * N_Y);
        mmd_XY = sum(sum(c_K .* K)) + sum(sum(c_L .* L)) - sum(sum(c_KL .* KL));
        mmd_XY = sqrt(mmd_XY);
    end

    function H = rbf_dot(Algo, X, Y, deg)
        % Author：kailugaji
        % 高斯核函数/径向基函数 K(x, y)=exp(-d^2/Sigma), d=(x-y)^2, 假设X与Y维度一样
        % Deg is kernel size,高斯核的sigma
        [N_X, ~] = size(X);
        [N_Y, ~] = size(Y);
        G = sum((X .* X), 2);
        H = sum((Y .* Y), 2);
        Q = repmat(G, 1, N_Y(1));
        R = repmat(H', N_X(1), 1);
        H = Q + R - 2 * X * Y';
        H = exp(-H / 2 / deg^2); %N_X*N_Y
    end
end
end
