classdef MO_MTEA_PAE < Algorithm
% <Multi-task> <Multi-objective> <None/Constrained> <Year: 2025>

%------------------------------- Reference --------------------------------
% @Article{Gu2025MTEA-PAE,
%   title      = {Progressive Auto-Encoding for Domain Adaptation in Evolutionary Multi-Task Optimization},
%   author     = {Qiong Gu and Yanchi Li and Wenyin Gong and Zhiyuan Yuan and Bin Ning and Chunyang Hu and Jicheng Wu},
%   journal    = {Applied Soft Computing},
%   year       = {2025},
%   issn       = {1568-4946},
%   pages      = {113916},
%   doi        = {https://doi.org/10.1016/j.asoc.2025.113916},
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
    Seg = 10
    TNum = 20
    TGap = 5
    F = 0.5
    CR = 0.9
    MuC = 20
    MuM = 15
end

methods
    function Parameter = getParameter(Algo)
        Parameter = {'Seg: Segment Num', num2str(Algo.Seg), ...
                'T: Transfer Num', num2str(Algo.TNum), ...
                'G: Transfer Gap', num2str(Algo.TGap), ...
                'F: Mutation Factor', num2str(Algo.F), ...
                'CR: Crossover Rate', num2str(Algo.CR), ...
                'MuC: Simulated Binary Crossover', num2str(Algo.MuC), ...
                'MuM: Polynomial Mutation', num2str(Algo.MuM)};
    end

    function Algo = setParameter(Algo, Parameter)
        i = 1;
        Algo.Seg = str2double(Parameter{i}); i = i + 1;
        Algo.TNum = str2double(Parameter{i}); i = i + 1;
        Algo.TGap = str2double(Parameter{i}); i = i + 1;
        Algo.F = str2double(Parameter{i}); i = i + 1;
        Algo.CR = str2double(Parameter{i}); i = i + 1;
        Algo.MuC = str2double(Parameter{i}); i = i + 1;
        Algo.MuM = str2double(Parameter{i}); i = i + 1;
    end

    function run(Algo, Prob)
        Algo.TNum = min(Algo.TNum, fix(Prob.N / 2));
        SegGap = fix(Prob.maxFE / (Prob.T * Prob.N * Algo.Seg));
        Pop = cell(1, Prob.T);
        Fit = cell(1, Prob.T);
        for t = 1:Prob.T
            Decs = lhsdesign(Prob.N, max(Prob.D));
            for i = 1:Prob.N
                Pop{t}(i) = Individual_PAE();
                Pop{t}(i).Dec = Decs(i, :);
            end
            Pop{t} = Algo.Evaluation(Pop{t}, Prob, t);
            [Pop{t}, Fit{t}] = Selection_SPEA2(Pop{t}, Prob.N);
        end
        Arc = Pop;
        DisPop = Pop;
        SuccT = Algo.TNum * ones(Prob.T, 2);
        SuccG = Prob.N * ones(Prob.T, 2);
        SumT = SuccT;
        SumG = SuccG;

        while Algo.notTerminated(Prob, Pop)
            % Generate Offsprings
            Off = cell(1, Prob.T);
            for t = 1:Prob.T
                Off{t} = Algo.Generation(Pop{t}, SuccG(t, :) ./ SumG(t, :));
            end

            if Algo.TNum > 0 && mod(Algo.Gen, Algo.TGap) == 0
                % Knowledge Transfer
                Arc_back = Arc;
                for t = 1:Prob.T
                    [DisPop{t}, fit] = Selection_SPEA2(DisPop{t}, Prob.N);
                    Arc{t} = Pop{t};
                    [Arc{t}, fit] = Selection_SPEA2(Arc{t}, Prob.N);
                end

                type_flag = zeros(Prob.T, Algo.TNum);
                trPop_Store = cell(1, Prob.T);
                for t = 1:Prob.T
                    k = randi(Prob.T);
                    while k == t, k = randi(Prob.T); end
                    trPop = repmat(Individual_PAE(), 1, Algo.TNum);
                    count = 1;

                    % Segment Transfer
                    if sum(Fit{k} < 1) < Algo.TNum
                        sBestDec = Pop{k}(1:Algo.TNum).Decs;
                    else
                        idx = find(Fit{k} < 1);
                        sBestDec = Pop{k}(idx(randperm(length(idx), Algo.TNum))).Decs;
                    end
                    sBestDec = sBestDec(:, 1:Prob.D(k));
                    tDis = DisPop{t}.Decs;
                    kDis = DisPop{k}.Decs;
                    SegDec = NFC(tDis(:, 1:Prob.D(t)), kDis(:, 1:Prob.D(k)), sBestDec, 'poly');
                    SegDec = [SegDec, rand(Algo.TNum, max(Prob.D) - Prob.D(t))];

                    % Stochastic Replacement Transfer
                    sBestDec = Arc{k}(1:Algo.TNum).Decs;
                    sBestDec = sBestDec(:, 1:Prob.D(k));
                    tDis = Arc{t}.Decs;
                    kDis = Arc{k}.Decs;
                    StoDec = NFC(tDis(:, 1:Prob.D(t)), kDis(:, 1:Prob.D(k)), sBestDec, 'poly');
                    StoDec = [StoDec, rand(Algo.TNum, max(Prob.D) - Prob.D(t))];

                    pT = SuccT(t, :) ./ SumT(t, :);
                    for i = 1:Algo.TNum
                        temp = Individual_PAE();
                        if rand() < pT(1) / (pT(1) + pT(2))
                            type_flag(t, i) = 1;
                            temp.Dec = SegDec(i, :);
                            temp.KT = 1;
                            temp.OP = 0;
                        else
                            type_flag(t, i) = 2;
                            temp.Dec = StoDec(i, :);
                            temp.KT = 2;
                            temp.OP = 0;
                        end
                        temp.Dec = clipNormalizedDecisions(temp.Dec);
                        trPop(count) = temp;
                        count = count + 1;
                    end
                    replace_idx = randperm(length(Off{t}), length(trPop));
                    Off{t}(replace_idx) = trPop;
                    trPop_Store{t} = trPop;
                end
                Arc = Arc_back;
            end

            if mod(Algo.Gen, SegGap) == 0
                DisPop = Pop;
            end

            % Environmental Selection
            for t = 1:Prob.T
                for i = 1:Prob.N
                    Pop{t}(i).KT = 0;
                    Pop{t}(i).OP = 0;
                end

                % Elite solution transfer
                k = randi(Prob.T);
                while k == t, k = randi(Prob.T); end
                rnd_idx = randi(Prob.N);
                Off{t}(rnd_idx) = Pop{k}(1);
                Off{t}(rnd_idx).KT = 3;
                Off{t}(rnd_idx).OP = 0;

                SumT(t, 1) = SumT(t, 1) + sum([Off{t}.KT] == 1);
                SumT(t, 2) = SumT(t, 2) + sum([Off{t}.KT] == 2);
                SumG(t, 1) = SumG(t, 1) + sum([Off{t}.OP] == 1);
                SumG(t, 2) = SumG(t, 2) + sum([Off{t}.OP] == 2);

                Off{t} = Algo.Evaluation(Off{t}, Prob, t);

                temp = [Pop{t}, Off{t}];
                [Pop{t}, Fit{t}, Next] = Selection_SPEA2(temp, Prob.N);
                Failed = temp(~Next);

                SuccT(t, 1) = SuccT(t, 1) + sum([Pop{t}.KT] == 1);
                SuccT(t, 2) = SuccT(t, 2) + sum([Pop{t}.KT] == 2);
                SuccG(t, 1) = SuccG(t, 1) + sum([Pop{t}.OP] == 1);
                SuccG(t, 2) = SuccG(t, 2) + sum([Pop{t}.OP] == 2);

                Arc{t} = [Arc{t}, Failed];
                Arc{t} = Arc{t}(randperm(length(Arc{t}), Prob.N));
            end
        end
    end

    function Off = Generation(Algo, Pop, pG)
        count = length(Pop);
        % Draw the tournament pool before choosing an operator for each child.
        parents = selectTournamentIndices(2, 2 * count, 1:count);
        Off = Pop;
        for i = 1:count
            if rand() < pG(1) / (pG(1) + pG(2))
                % Pop is sorted by rank. Test the random threshold before
                % excluding duplicates to preserve the sampling sequence.
                first = randi(count);
                while rand() > (count - first) / count || first == i
                    first = randi(count);
                end
                second = randi(count);
                while rand() > (count - second) / count || second == i || second == first
                    second = randi(count);
                end
                third = randi(count);
                while third == i || third == first || third == second
                    third = randi(count);
                end

                Off(i).Dec = Pop(first).Dec + Algo.F * (Pop(second).Dec - Pop(third).Dec);
                Off(i).Dec = binomialCrossover(Off(i).Dec, Pop(i).Dec, Algo.CR);
                Off(i).OP = 1;
            else
                first = parents(i);
                second = parents(i + fix(count / 2));
                Off(i) = Pop(first);
                partner = Pop(second).Dec;
                Off(i).Dec = simulatedBinaryCrossover(Off(i).Dec, partner, Algo.MuC);
                Off(i).Dec = polynomialMutation(Off(i).Dec, Algo.MuM);
                Off(i).OP = 2;
            end
            Off(i).KT = 0;
            Off(i).Dec = clipNormalizedDecisions(Off(i).Dec);
        end
    end
end
end
