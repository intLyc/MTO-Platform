classdef LSHADE44 < Algorithm
% <Single-task> <Single-objective> <None/Constrained> <Year: 2017>

%------------------------------- Reference --------------------------------
% @InProceedings{Polakova2017LSHADE44,
%   title     = {L-shade with Competing Strategies Applied to Constrained Optimization},
%   author    = {Poláková, Radka},
%   booktitle = {2017 IEEE Congress on Evolutionary Computation (CEC)},
%   year      = {2017},
%   pages     = {1683-1689},
%   doi       = {10.1109/CEC.2017.7969504},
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
    P = 0.2
    H = 10
    R = 18
    A = 2.1
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'P: 100p% top as pbest', num2str(Algo.P), ...
                'H: success memory size', num2str(Algo.H), ...
                'R: multiplier of init pop size', num2str(Algo.R), ...
                'A: archive size', num2str(Algo.A)};
    end

    function Algo = setParameter(Algo, Parameter)
        i = 1;
        Algo.P = str2double(Parameter{i}); i = i + 1;
        Algo.H = str2double(Parameter{i}); i = i + 1;
        Algo.R = str2double(Parameter{i}); i = i + 1;
        Algo.A = str2double(Parameter{i}); i = i + 1;
    end

    function run(Algo, Prob)
        % Initialization
        Nmin = 4;
        STNum = 4;
        n0 = 2;
        delta = 1 / (5 * STNum);
        for t = 1:Prob.T
            Ninit(t) = round(Algo.R .* Prob.D(t));
            population{t} = Initialization_One(Algo, Prob, t, Individual_DE44, Ninit(t));
            STRecord{t} = zeros(1, STNum) + n0;
            for k = 1:STNum
                Hidx{t, k} = 1;
                MF{t, k} = 0.5 .* ones(Algo.H, 1);
                MCR{t, k} = 0.5 .* ones(Algo.H, 1);
            end
            archive{t} = Individual_DE44.empty();
        end

        while Algo.notTerminated(Prob, population)
            for t = 1:Prob.T
                N = round((Nmin - Ninit(t)) / Prob.maxFE * Algo.FE + Ninit(t));
                % Calculate individual F and CR and ST
                roulette = STRecord{t} / sum(STRecord{t});
                for i = 1:length(population{t})
                    % Stragety Roulette Selection
                    r = rand();
                    for k = 1:STNum
                        if r <= sum(roulette(1:k))
                            st = k;
                            break;
                        end
                    end
                    if min(roulette) < delta
                        STRecord{t} = zeros(1, STNum) + n0;
                        roulette = STRecord{t} / sum(STRecord{t});
                    end
                    population{t}(i).ST = st;

                    idx = randi(Algo.H);
                    uF = MF{t, st}(idx);
                    population{t}(i).F = uF + 0.1 * tan(pi * (rand() - 0.5));
                    while (population{t}(i).F <= 0)
                        population{t}(i).F = uF + 0.1 * tan(pi * (rand() - 0.5));
                    end
                    population{t}(i).F(population{t}(i).F > 1) = 1;

                    uCR = MCR{t, st}(idx);
                    population{t}(i).CR = normrnd(uCR, 0.1);
                    population{t}(i).CR(population{t}(i).CR > 1) = 1;
                    population{t}(i).CR(population{t}(i).CR < 0) = 0;
                end

                % Generation
                union = [population{t}, archive{t}];
                offspring = Algo.Generation(population{t}, union);
                % Evaluation
                offspring = Algo.Evaluation(offspring, Prob, t);
                % Selection
                [~, replace] = replacePairwise(population{t}, offspring);
                replace = reshape(replace, 1, []);

                % Calculate SF SCR
                is_used = hist([population{t}(replace).ST], 1:STNum);
                STRecord{t} = STRecord{t} + is_used;
                for k = 1:STNum
                    k_idx = [population{t}.ST] == k;
                    SF = [population{t}(replace & k_idx).F];
                    SCR = [population{t}(replace & k_idx).CR];
                    dif = population{t}(replace & k_idx).CVs' - offspring(replace & k_idx).CVs';
                    dif_obj = population{t}(replace & k_idx).Objs' - offspring(replace & k_idx).Objs';
                    dif_obj(dif_obj < 0) = 0;
                    dif(dif <= 0) = dif_obj(dif <= 0);
                    dif = dif ./ sum(dif);
                    % update MF MCR
                    if ~isempty(SF)
                        MF{t, k}(Hidx{t, k}) = sum(dif .* (SF.^2)) / sum(dif .* SF);
                        MCR{t, k}(Hidx{t, k}) = sum(dif .* SCR);
                    else
                        MF{t, k}(Hidx{t, k}) = MF{t, k}(mod(Hidx{t, k} + Algo.H - 2, Algo.H) + 1);
                        MCR{t, k}(Hidx{t, k}) = MCR{t, k}(mod(Hidx{t, k} + Algo.H - 2, Algo.H) + 1);
                    end
                    Hidx{t, k} = mod(Hidx{t, k}, Algo.H) + 1;
                end

                archive{t} = [archive{t}, population{t}(replace)];
                if length(archive{t}) > round(Algo.A * N)
                    archive{t} = archive{t}(randperm(length(archive{t}), round(Algo.A * N)));
                end

                population{t}(replace) = offspring(replace);

                % Linear Population Size Reduction
                if length(population{t}) > N
                    [~, rank] = sortrows([population{t}.CVs, population{t}.Objs], [1, 2]);
                    population{t} = population{t}(rank(1:N));
                end
            end
        end
    end

    function offspring = Generation(Algo, population, union)
        offspring = generateDE44Offspring(Algo, population, union);
    end
end
end
