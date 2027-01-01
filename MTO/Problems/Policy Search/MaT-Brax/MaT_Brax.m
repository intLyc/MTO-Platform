classdef MaT_Brax < Problem
% <Many-task> <Single-objective> <None>
% Brax Benchmark with Online Welford Normalization

%------------------------------- Reference --------------------------------
% @InProceedings{Li2027GemNES,
%   author    = {Li, Yanchi and Liu, Jiao and Gong, Wenyin and Gu, Qiong and Han, Honggui and Ong, Yew-Soon},
%   booktitle = {International Conference on Learning Representations},
%   title     = {Consensus Accelerates Evolution: Black-Box Many-Task Optimization via Information-Geometric Consensus},
%   year      = {2027},
%   note      = {Accepted},
%   url       = {https://openreview.net/forum?id=aMg25b6WKq},
% }
%--------------------------------------------------------------------------
% @inproceedings{brax2021github,
%   author = {C. Daniel Freeman and Erik Frey and Anton Raichuk and Sertan Girgin and Igor Mordatch and Olivier Bachem},
%   title = {Brax - A Differentiable Physics Engine for Large Scale Rigid Body Simulation},
%   booktitle = {Proceedings of the Neural Information Processing Systems Track on Datasets and Benchmarks},
%   volume = {1},
%   url = {http://github.com/google/brax},
%   year = {2021},
% }
%--------------------------------------------------------------------------

%------------------------------- Copyright --------------------------------
% Copyright (c) Yanchi Li. You are free to use the MToP for research
% purposes. All publications which use this platform should acknowledge
% the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming,
% S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for
% Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., 2026"

properties (Access = public)
    hiddenLayers = 4;
    hiddenSize = 32;
    numRollouts = 5;
    envNames = {'inverted_pendulum', ...
            'inverted_double_pendulum', ...
            'reacher', 'pusher', 'swimmer', ...
            'halfcheetah', 'hopper', 'walker2d', ...
            'ant', 'humanoid'};

    % Welford statistics storage
    ObsMean = {};
    ObsStd = {};
    ObsM2 = {}; % Sum of squares of differences from the current mean
    ObsCount = {}; % Total number of observations seen

    initSolutionMean = {};
    initSigmaScale = {};
end

properties (Hidden, SetAccess = private)
    PolicyNormalizer = {};
end

methods
    function Prob = MaT_Brax(varargin)
        Prob = Prob@Problem(varargin);
        % Paper setting: 50 samples per task update and 50,000 function
        % evaluations per task (500,000 total over the ten tasks).
        Prob.N = 50;
        Prob.maxFE = Prob.T * 50000;
        Prob.ReEvalBest = true;
        Prob.Bounded = false;
    end

    function Parameter = getParameter(Prob)
        Parameter = {'HiddenLayers', num2str(Prob.hiddenLayers), ...
                'HiddenSize', num2str(Prob.hiddenSize), ...
                'NumRollouts', num2str(Prob.numRollouts)};
        Parameter = [Prob.getRunParameter(), Parameter];
    end

    function Prob = setParameter(Prob, Parameter)
        Prob.hiddenLayers = str2double(Parameter{3});
        Prob.hiddenSize = str2double(Parameter{4});
        Prob.numRollouts = str2double(Parameter{5});
        Prob.setRunParameter(Parameter(1:2));
    end

    % ---------------------------------------------------------
    % 1. Initialization
    % ---------------------------------------------------------
    function setTasks(Prob)
        current_dir = fileparts(mfilename('fullpath'));
        sys_path = py.sys.path;
        if sys_path.count(current_dir) == 0
            sys_path.append(current_dir);
        end
        try
            runner = py.importlib.reload(py.importlib.import_module('brax_runner'));
        catch
            runner = py.importlib.import_module('brax_runner');
        end

        Prob.T = length(Prob.envNames);
        Prob.PolicyNormalizer = cell(1, Prob.T);
        Prob.ObsMean = cell(1, Prob.T);
        Prob.ObsStd = cell(1, Prob.T);
        Prob.ObsM2 = cell(1, Prob.T);
        Prob.ObsCount = cell(1, Prob.T);
        Prob.initSolutionMean = cell(1, Prob.T);

        % Loop through each task to set up dimensions and initial solutions
        for i = 1:Prob.T
            envRealIdx = i - 1;

            info = runner.get_env_info(int32(envRealIdx));
            oDim = double(info{1}); % Observation Dim
            aDim = double(info{2}); % Action Dim

            % --- Dimension Calculation & Initialization ---
            h = Prob.hiddenSize;
            n_layers = Prob.hiddenLayers;
            init_vec = [];

            % 1. Bias 1
            dim_b1 = h; b1 = zeros(1, dim_b1); init_vec = [init_vec, b1];
            % 2. Middle Layers
            limit_mid = sqrt(3 / h);
            for l = 1:(n_layers - 1)
                W_mid = (rand(1, h * h) * 2 * limit_mid) - limit_mid;
                b_mid = zeros(1, h);
                init_vec = [init_vec, W_mid, b_mid];
            end
            dim_middle = (n_layers - 1) * (h * h + h);
            % 3. Output Layer
            limit_out = sqrt(3 / h);
            W_out = (rand(1, h * aDim) * 2 * limit_out) - limit_out;
            b_out = zeros(1, aDim);
            init_vec = [init_vec, W_out, b_out];
            dim_output = (h * aDim) + aDim;
            % 4. Weight 1 (Input -> Hidden)
            limit_in = sqrt(3 / oDim);
            W1 = (rand(1, oDim * h) * 2 * limit_in) - limit_in;
            init_vec = [init_vec, W1];
            dim_w1 = oDim * h;

            D_task = dim_b1 + dim_middle + dim_output + dim_w1;
            Prob.D(i) = D_task;
            Prob.M(i) = 1;
            Prob.initSolutionMean{i} = init_vec;

            % Set Bounds
            Prob.Lb{i} = -1 * ones(1, D_task);
            Prob.Ub{i} = 1 * ones(1, D_task);

            % Set Initial Sigma Scale
            if strcmp(Prob.envNames{i}, 'swimmer') || ...
                    strcmp(Prob.envNames{i}, 'halfcheetah') || ...
                    strcmp(Prob.envNames{i}, 'hopper') || ...
                    strcmp(Prob.envNames{i}, 'walker2d')
                % sigma0=0.2
                Prob.initSigmaScale{i} = 0.2/0.3/2;
            else
                % sigma0=0.05
                Prob.initSigmaScale{i} = 0.05/0.3/2;
            end

            % --- Initialize Welford Statistics ---
            % Start with epsilon count, 0 mean, 1 std
            Prob.ObsCount{i} = 1e-4;
            Prob.ObsMean{i} = zeros(1, oDim);
            Prob.ObsM2{i} = zeros(1, oDim);
            Prob.ObsStd{i} = ones(1, oDim);
        end
    end

    % ---------------------------------------------------------
    % 2. Evaluation with Online Update
    % ---------------------------------------------------------
    function [Obj, Con] = evaluate(Prob, x, t)
        dim = Prob.D(t);
        % Keep invalid policies out of both sampling and observation statistics.
        valid = all(isfinite(x(:, 1:dim)), 2);
        Obj = inf(size(x, 1), 1);
        Con = zeros(size(x, 1), 1);
        if ~any(valid), return; end

        envRealIdx = t - 1;
        % Preserve the batch axis when only one policy is evaluated.
        params_matrix = py.numpy.array(x(valid, 1:dim), dtype = py.numpy.float32, ndmin = int32(2));

        currentMean = Prob.ObsMean{t};
        currentStd = Prob.ObsStd{t};
        pyMean = py.numpy.array(currentMean, dtype = py.numpy.float32);
        pyStd = py.numpy.array(currentStd, dtype = py.numpy.float32);

        seed = int32(randi(2^30));

        % Call Python
        runner = py.importlib.import_module('brax_runner');
        result_list = runner.run_episode( ...
            int32(envRealIdx), ...
            params_matrix, ...
            int32(Prob.hiddenSize), ...
            int32(Prob.numRollouts), ...
            pyMean, ...
            pyStd, ...
            int32(Prob.hiddenLayers), ...
            seed ...
        );

        % Parse Python return data
        py_data = cell(result_list);

        scores = double(py_data{1});
        Obj(valid) = -scores';
        % Save the transform used by this batch, before adding its observations.
        Prob.PolicyNormalizer{t} = struct('mean', currentMean, 'std', currentStd);

        % --- Retrieve Batch Statistics ---
        batch_n = double(py_data{2});
        batch_mean = double(py_data{3});
        batch_m2 = double(py_data{4});

        % --- Perform Welford Update in MATLAB ---
        n_a = Prob.ObsCount{t};
        mean_a = Prob.ObsMean{t};
        m2_a = Prob.ObsM2{t};

        n_b = batch_n;
        mean_b = batch_mean;
        m2_b = batch_m2;

        n_new = n_a + n_b;
        delta = mean_b - mean_a;

        mean_new = mean_a + delta * (n_b / n_new);
        m2_new = m2_a + m2_b + (delta.^2) * (n_a * n_b / n_new);

        Prob.ObsCount{t} = n_new;
        Prob.ObsMean{t} = mean_new;
        Prob.ObsM2{t} = m2_new;

        variance = m2_new ./ max(1, n_new - 1);
        Prob.ObsStd{t} = sqrt(variance +1e-6);
    end
end
end
