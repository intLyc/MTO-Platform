# Using MToP in another project

Add the absolute `MTO/CommandLine` directory to call the solver from an application. The new execution functions restore the caller's folder, MATLAB path and random stream on return, including on errors. They run in memory by default. The same path supports discovery and analysis. For repeated calls, add the `MTO` directory and call `mto_setup` once.

## Solve a bounded problem

```matlab
addpath('/path/to/MTO/CommandLine');
cost = @(X) sum((X-0.2).^2,2);
limit = @(X) sum(X,2)-1;
lb = -ones(1,5);
ub = ones(1,5);
[x,f,info] = mto_solve('DE',cost,lb,ub,'Constraint',limit, ...
    'N',20,'maxFE',1000,'GlobalSeed',2333);
disp(info.Feasible);
disp(info.FE);
```

The callback receives **real decision rows**. An N-by-D input returns N-by-M objective values to minimize. Optional inequality constraints return N-by-K values with C ≤ 0 feasible. The platform computes CV by summing the positive parts. Set `'Vectorized',false` to pass one row at a time. Set `'M',2` for two objectives. Bounds must be finite, with one entry per variable.

```matlab
twoCosts = @(X) [sum(X.^2,2), sum((X-1).^2,2)];
[X,F,info] = mto_solve('NSGA_II',twoCosts,lb,ub,'M',2, ...
    'N',40,'maxFE',2000,'ResultsNum',10);
```

For one objective the solver returns its recorded best, which may be infeasible. For multiple objectives it returns feasible nondominated rows from the final population, possibly empty. `info.FinalPopulation` includes X, F and CV for each task. For single-objective runs it contains the recorded best. `info.History` contains the sampled Obj, CV and Dec in the native command-line layout and their recorded checkpoint information. The actual evaluation count `info.FE` can exceed maxFE at an iteration boundary.

For the accepted keys, text choices and aliases, inspect `mto_info('DE','Algorithms').ParameterSchema`. Use a catalog name or a structure such as `struct('Name','DE','Parameters',struct('F',0.6,'CR',0.9))`. The standalone solver performs one repetition, saves decisions and accepts GlobalSeed, ResultsNum, Verbose, SaveName and Overwrite. To adjust an already constructed Problem, configure that object first.

## Run multiple tasks or compare algorithms

The [example application](Examples/Application.m) defines two tasks with different dimensions, bounds and constraints. Save the factory in your project. Each task accepts Fnc, Lb, Ub and optional M, Constraint, Optimum and Vectorized. All tasks in a problem must be single-objective or all must be multi-objective.

```matlab
P = Application();
[X,F,info] = mto_solve('MFEA',P);
disp(X{2});

A = struct('Name','MFEA','Parameters',struct('RMP',0.2));
D = mto_run({A,'MFDE','DE'},P,'Reps',3,'ResultsNum',7, ...
    'GlobalSeed',2333,'SaveDec',true);
```

With multiple tasks, X and F have one cell per task, trimmed to its actual dimension. Existing Algorithm and Problem objects remain handle objects. Runs can update their internal state. Rebuild them from a factory when independent state is needed. The platform cannot restore side effects of arbitrary callbacks, external simulators or worker sessions.

`mto_run` also accepts arrays of catalog specifications. Call `mto_validate` to check the same configuration before running. Supply `SaveName` to persist the data. See [analysis and export](Command-Line.md).

For multi-objective tasks, declare a verified `Reference.Front` for IGD and IGD+ or a separate `Reference.HVPoint` for fixed-point HV. You can provide both. The legacy `Optimum` input remains available. Without a known front, populations, pooled HV and Spread still work. Pass `'Reference',P` to `mto_metric` or `mto_report` for a live problem. New MAT archives carry the settings required for analysis. Use `plan.Reference` from `mto_run` or `info.Reference` from `mto_solve` to inspect or reuse them. See the [complete example](References.md#declare-a-front).

## Register an application for JSON

A trusted MATLAB caller provides a structure mapping an application name to a factory or FunctionProblem. A JSON file can select that name. It cannot define the function body. Keep the name equal to the problem's Name. Record a Version and use `InputFiles` to hash model input files. Retain the project and data for future replay.

```matlab
registry = struct('Application',@Application);
reply = mto_agent(struct('Action','solve','Algorithm','MFEA', ...
    'Application','Application','OutputDir','PlantRun'),registry);
assert(reply.Ok);
report = mto_replay(reply.Result.DataFile,'Applications',registry);
assert(report.Matched);
```

## Use a benchmark in an external solver

```matlab
P = mto_problem('CMT1','N',20,'maxFE',1000,'Parameters',struct('Dim',10));
[lb,ub] = mto_bounds(P,1);
[F,C,CV] = mto_evaluate(P,[lb;ub],1);
[F2,C2] = mto_evaluate(P,[zeros(1,10);ones(1,10)],1,'Space','Normalized');
```

The task index defaults to 1. Normalized decisions are mapped once from the unit cube. Real inputs follow the problem's own boundary policy. Direct evaluations use the caller's random stream. The external solver owns its evaluation budget. For many calls, run `mto_setup` once to keep the platform on the path.

## Analyze values from an external optimizer

After `mto_setup`, adapt numeric values in problem-by-algorithm-by-repetition order. There is no requirement to invent a population or convergence history.

```matlab
values = cat(3,[3 1;4 2],[2 1;3 4],[4 2;1 3]);
R = mto_result(values,'Problems',{'P1','P2'}, ...
    'Algorithms',{'A','B'},'Direction','Min');
T = mto_table(R,'Show','Mean&Std');
S = mto_stats(R,'Test','Wilcoxon Signed-rank');
mto_export(T,'Comparison.csv');
```

The general MATLAB utilities also remain callable after setup. See [nondominated sorting](../MTO/Shared/Multi-objective/sortNondominated.m), [constraint-aware selection](../MTO/Algorithms/Utils/Constrained/bestByFeasibility.m), [boundary handling](../MTO/Algorithms/Utils/Boundary/README.md), [GA crossover](../MTO/Algorithms/Utils/Operator/simulatedBinaryCrossover.m), [mutation](../MTO/Algorithms/Utils/Operator/polynomialMutation.m) and [DE crossover](../MTO/Algorithms/Utils/Operator/binomialCrossover.m). Check the expected representation of each operator before applying it to real decision vectors.
