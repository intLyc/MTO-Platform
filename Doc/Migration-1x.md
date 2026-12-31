# Using 1.x algorithms and problems with MToP 2.0

[User guide](User-Guide.md) · [中文指南](User-Guide-CN.md) · [Reference settings](References.md)

## Try the existing class first

Start in the current `MTO` folder and run `mto_setup()`. Add the directories containing your own subclasses and their helpers. Keep one copy of each platform base class on the path. Check `which Algorithm -all`, `which Individual -all`, `which Problem -all` and the names of your extensions.

The following example uses built-in classes. Replace them with your objects to check a custom implementation outside the catalog. Choose a population size and budget supported by your algorithm.

```matlab
a = NSGA_II();
p = CEC17_MTMO1_CI_HS();
p.setRunParameter({'16','192'});
cfg = struct('Algorithms',{{a}},'Problems',{{p}},'Metrics','IGD');
plan = mto_validate(cfg);
D = mto_run({a},{p},'GlobalSeed',2333,'Reps',1,'SaveDec',true);
R = mto_metric(D,'IGD');
disp(R.TableData);
```

To appear in the GUI and name-based Agent calls, place the class in a subfolder of `MTO/Algorithms` or `MTO/Problems`. Keep the file and class names identical, the catalog tags on line two, and support a display name in the constructor.

| Check | Current interface |
| --- | --- |
| Algorithm entry | Keep `run(Algo,Prob)`. Pass the task populations to `Algo.notTerminated(Prob,pop)` for multi-objective runs. |
| Evaluation | `Algo.Evaluation(pop,Prob,t)` maps normalized decisions and counts evaluations. `Prob.evaluate(X,t)` accepts real-space values. Avoid mapping or counting twice. |
| Problem entry | Keep `setTasks(Prob)` and fill the object's task properties. It runs during base construction. |
| Parameters | `getParameter()` alternates labels and values. Pass just the values to `setParameter` in the existing order. |
| Resources | Resolve local files with `fullfile(fileparts(mfilename('fullpath')),filename)`. Check native binaries with `mto_doctor()`. |
| Old experiment files | Load existing `MTOData` with `mto_load`. There is no field conversion. Inspect the reference status before computing tables. |

## Where code lives

Run `mto_setup()` once from the current `MTO` folder after updating. Remove old installation paths from your startup script. Use `mto_doctor()` to check for shadowed functions.

| What you want to change | Where to look under `MTO` |
| --- | --- |
| An algorithm or a benchmark | Start with the class links in [Algorithms](Algorithms.md) or [Problems](Problems.md). Keep suite data next to the benchmark. |
| One algorithm family | Keep local functions in the class file or a sibling `private/` folder. MATLAB resolves these for the parent folder. |
| Operators used by several algorithms | [Algorithms/Utils](../MTO/Algorithms/Utils/) groups variation, selection, transfer, history and plotting by purpose. |
| Experiment execution | [Shared/Experiment](../MTO/Shared/Experiment/) runs repetitions and collects results. |
| Archive operations | [Shared/Data](../MTO/Shared/Data/) reads, writes and validates data. `ProcessMTOData` coordinates the transformations in `private/`. |
| Scores and saved measurements | [Metrics](../MTO/Metrics/) implements metrics. [Shared/MetricCache](../MTO/Shared/MetricCache/) resolves and reuses them. |
| Seeds, source checks and replay | [Shared/Reproducibility](../MTO/Shared/Reproducibility/) records the experiment and maps processed results to their sources. |
| User-facing entry points | [CommandLine](../MTO/CommandLine/) and [GUI](../MTO/GUI/) share the same data, calculation and plotting functions. |

## Optional extension methods

Most 1.x classes need no changes. Keep specialized rules with the class that owns them. No central list of solver or problem names is required.

| When your extension needs to | What to implement |
| --- | --- |
| Check a problem or an algorithm–problem pair | Define `validateRun(Prob)` on the problem or `validateRun(Algo,Prob)` on the algorithm. The command line calls these before execution. A solver that also needs the check in direct or GUI calls can invoke it at the start of `run`. |
| Save a generated problem instance | Expose the numeric instance as the public read-only property `TaskParameters`. Accept it as a second constructor argument after the display name. Restore the instance before the first `setTasks` and keep it across subsequent calls. See [PKACP](Reproducibility.md#record-new-experiments). |
| Use a compiled benchmark | `assignBenchmarkTasks` collects the optional `RequiredMex` name on each task. A custom `setTasks` can instead set `Prob.RequiredMex` to a cell array of MEX names. The planner checks the binaries and metadata records their digests. |
| Supply a proven componentwise lower bound for fixed-point HV | Return a finite row of `M` values from `getHVLowerBound(Prob,task)`. Return `[]` when unknown. See [reference handling](References.md). |
| Add a derived metric or a summary across runs | Declare its inputs beside its function in [Metrics](Metrics.md#adding-a-metric). |

Code that used `MetricDependency(name)` can read `spec.Base` from `spec = MetricDefinition(name)`. The original helper remains in [Compatibility](../MTO/Compatibility/).

Keep validation deterministic. Check dimensions and available parents without evaluating an objective, consuming random numbers or changing settings. Checks may run more than once. A subclass may override its parent’s check when it changes the underlying operator.

## Run existing scripts

The six [run options](Command-Line.md#run-options) now follow a consistent naming convention. For example, `'Par_Flag',true,'Global_Seed',5` and `'Parallel',true,'GlobalSeed',5` specify the same run. Old positional calls, saved configurations and `plan.Options` fields remain supported. Supplying both spellings of a setting in one call raises `MToP:ConflictingOption`. Keep the original property names inside classes, including `Algo.Save_Dec` and `Algo.Result_Num`.

## Access earlier generations

All algorithms, including 1.x subclasses, now inherit `KeepAllHistory = false`. The generation counter still advances. For a non-streaming solver that needs only the latest recorded generation, use `Algo.Result(t,end)` and `Algo.FE_Gen(end)` after the first record instead of indexing by generation number. Stream solvers sample each task's `TaskHistory` and skip the global `Result` trace.

If a solver or callback reads older generations or needs every evaluation batch in `TaskHistory` or `StreamLog`, enable full history before the run. For an existing MATLAB object, set the property directly.

```matlab
a = DE();
a.KeepAllHistory = true;
p = Func_Sphere();
p.N = 8;
p.maxFE = 80;
D = mto_run({a},{p},'ResultsNum',5);
disp(a.FE_Gen);  % All 10 generations for this serial run
```

The GUI and name-based calls such as `mto_run('TraceDE',{p})` construct a new object. If your solver requires full history, set `Algo.KeepAllHistory = true` in its constructor after the superclass call. For example, save the following subclass as `MTO/Algorithms/TraceDE/TraceDE.m` and rerun `mto_setup()` before selecting it.

```matlab
classdef TraceDE < DE
% <Single-task> <Single-objective> <None/Constrained> <Year: Unknown>
    methods
        function Algo = TraceDE(varargin)
            Algo = Algo@DE(varargin{:});
            Algo.KeepAllHistory = true;
        end
    end
end
```

Full history increases memory use with each generation. In either mode, `ResultsNum` controls the checkpoints returned by `Algo.getResult(Prob)` and saved in `MTOData`. For non-streaming solvers, `SaveDec` records decisions only at those checkpoints.

## Reuse built-in implementations

Existing subclasses can keep their original methods. For example, a DE subclass can still override `Generation(Algo,population)` and inherit `run`. A custom problem can still implement `setTasks(Prob)` directly. The shared task helpers keep each catalog entry and its evaluator in the original suite.

If you copied a built-in class into a project, add the current `MTO` tree with `mto_setup()` before using it. Keep any project-specific helpers on the path. Code copied from a new implementation may call a shared operator instead of defining it inline. The [compatibility directory](../MTO/Compatibility/) is needed only for old helper names. You do not need to edit archived `MTOData` or replace stored function handles.

When copying a solver such as MMTO-TGT, copy its `private/` folder with the class. A subclass that only inherits the original methods can use the installed parent. An override that calls a private helper directly needs its own implementation or a documented shared operator. Do not add `private/` to the MATLAB path. Standalone scripts using the full SOM Toolbox need their own installation.

## Update a custom algorithm

Existing subclasses can keep overriding `Evaluation` and `notTerminated`. The following names describe their side effects and forward to those same overrides. Choose one spelling per call.

| Existing call | Equivalent call | Contract |
| --- | --- | --- |
| `Algo.Evaluation(pop,Prob,t)` | `Algo.evaluatePopulation(pop,Prob,t)` | Supply normalized decisions. Capture the returned individuals. The wrapper forwards the requested output count, including an optional second flag. |
| `Algo.notTerminated(Prob,pop)` | `Algo.recordAndCheckProgress(Prob,pop)` | Record progress and test termination once per iteration, including the final check. Multi-objective algorithms pass a population cell indexed by task. Both forms also support the original single-objective call with the population omitted. |
| `Algo.FE < Prob.maxFE` | `Algo.hasEvaluationBudget(Prob)` | Read the total FE counter only. This query skips recording, drawing and callbacks. Keep the progress call in your main loop. |

`initializePopulations(Algo,Prob,Individual)` already evaluates the initial population. The decision rows have width `max(Prob.D)`. `Prob.evaluate(X,t)` takes real-space rows for task `t` and returns objectives and constraints. Use this lower-level interface for an external solver that manages its own evaluation budget.

For a streaming method, keep `StreamAlgorithm.run` in charge of arrivals and dispatch. Check `Algo.remainingFE(Prob,t)` before requesting a batch. Evaluation returns only the prefix that fits. Retain the unused tail for the next event. Evaluated candidates advance the task counter, total FE and clock, including transfer probes.

## Keep parameter names stable

The setter still consumes ordered text values. It may return the object or have no output. The existing `Parameters` record keeps its `Name`, `Key` and `Value` fields. The catalog also describes the accepted names and types in `ParameterSchema`.

```matlab
entry = mto_info('AEMEA','Algorithms');
disp(entry.ParameterSchema);
A = struct('Name','AEMEA','Parameters',struct('Operator','DE/GA','TransferGap',120));
P = struct('Name','AMTSO_Case1_P1','N',40,'maxFE',720);
plan = mto_validate(struct('Algorithms',{{A}},'Problems',{{P}}));
```

By default MToP derives keys from the display labels, as in 1.x. To change the labels in a custom class while keeping its old keys, copy the original keys in setter order to a public constant. For a class with two parameters named `F` and `CR`, the optional declaration is

```matlab
properties (Constant)
    ParameterKeys = {'F','CR'}
end
```

Use one unique MATLAB identifier per label. Keep the same order in `getParameter` and `setParameter`. If your class already declares an unrelated constant with this name, rename that constant or use the key list above. A label and its alias address the same parameter. Specify each setting only once.

Parameter types follow the values and labels returned by `getParameter`. A vector such as `'0.2 0.4 0.8'` accepts a numeric vector of the same length. A label such as `'Source scope (latest/active)'` declares a single choice. For `'Operator (Split with /)'`, a public property with default `Operator = 'GA/DE'` declares the available tokens. Keep value bounds in the setter. The catalog and replay use the same parameter order.

When a problem changes the budget as a function of dimension, omitting `maxFE` keeps its automatic rule. An explicit budget supplied in the same batch takes precedence in the GUI and command line.

## Shared functions

**The helper names in the left column are deprecated and will be removed in a future release.** MToP 2.0 keeps these forwarding functions in [MTO/Compatibility](../MTO/Compatibility/). Run `mto_setup()` from the `MTO` folder after an update. Replace any hard-coded paths to the original helper files. User code that calls the old names still works with this folder on the path.

The `mto` and `MTO_CMD` commands, base class extension methods and `MTOData` format remain supported. A custom algorithm can adopt the new names incrementally. Input order and the existing outputs are unchanged. Check `which functionName -all` before replacing a call if your project also contains a local implementation. The [compatibility directory](../MTO/Compatibility/) also retains the legacy utilities `Estimate`, `inimodel` and `Par` for existing scripts.

| 1.x name | 2.0 name | Behavior to preserve |
| --- | --- | --- |
| `Initialization` | `initializePopulations` | One evaluated population per task. The fourth argument overrides population size. |
| `BoundaryClip` | `clipNormalizedDecisions` | Take the real part. Omit the problem to clip unconditionally. |
| `GA_Crossover`, `GA_Mutation` | `simulatedBinaryCrossover`, `polynomialMutation` | A pair of children and a single mutated row, respectively. |
| `DE_Crossover`, `DE_Crossover_Exp` | `binomialCrossover`, `exponentialCrossover` | Pass the donor first. Class-specific implementations such as `CEDE_DRL.DE_Crossover_Exp` retain their own random draws. |
| `Selection_Tournament` | `replacePairwise` | Return a population and a replacement mask. |
| `TournamentSelection` | `selectTournamentIndices` | Draw K candidates for each selection and return the winners' indices. |
| `Selection_Elit` | `selectEliteSurvivors` | Select from parents and offspring, returning the selected pool indices. |
| `min_FP` | `bestByFeasibility` | Return the objective, violation and index. The threshold is optional. |
| `sort_FP`, `sort_EC` | `rankByFeasibility`, `rankByEpsilon` | The first ignores extra arguments for compatibility. The second uses the supplied threshold. |
| `UniformPoint`, `NDSort` | `generateUniformPoints`, `sortNondominated` | Use the actual point count. Both constrained and partial nondominated sorting are supported. |
| `trainNet`, `testNet` | `trainDropoutNetwork`, `predictDropoutNetwork` | Prediction also draws dropout masks. |
| `select_task`, `varOrder2`, `m_transfer1` | `selectSourceTask`, `matchTransferVariables`, `transferMappedDecisions` | Keep donor and target order. Matching mode 2 excludes the same coordinate within a task and assumes equal dimensions. |
| `mDA`, `AEMEA_mDA` | `mapEliteDecisions` | Supply target rows, paired source rows and source elites, in that order. |
| `InterCompare` | `compareConstraintLeaders` | Pass four equal-length columns, e.g. `compareConstraintLeaders(archive.Objs,archive.CVs,pop.Objs,pop.CVs)`. With row vectors, MATLAB sorts each pair separately and the counts are wrong for N ≥ 2. |
| `WeightGenerator` | `generateConstraintWeights` | Keep the objective and violation vectors in the same orientation. Check for an empty learning period before computing correlation or diversity change. |

For new methods, `generateGAOffspring(pop,muC,muM)` pairs in the given order. Pass `randperm(length(pop))` as a fourth argument only for shuffled pairing. An odd population produces one extra child. `generateDEOffspring(pop)` uses each individual's `F` and `CR` and random boundary reset. Both functions leave evaluation to the caller. `updateFrontRanks(objectives,ranks)` adds the last row. Supplying a third argument removes that row index from the original population.

If you copied an evaluator from CEC17-CSO 18 or 27, calculate every candidate's constraint with `x(:,1:end-1)`, `x(:,2:end)` and `sum(...,2)`. Check that evaluating a batch agrees with evaluating its rows separately within rounding error. The algorithm and problem method signatures are unchanged. See [which runs to repeat](Reproducibility.md#changes-affecting-earlier-results).

## Decide what the old optimum represents

- **Known front.** Keep a working `getOptimum(Prob)` returning one K-by-M reference set per task. Check `[refs,info] = mto_reference(p)`. For a certified one-row front declare `FrontKind='known'` explicitly with `Front`.
- **Fixed HV point only.** A subclass of [HVPointProblem](../MTO/Problems/HVPointProblem.m) provides only `getRefPoint(Prob)`. The base supplies the old `getOptimum` accessor. Existing `Problem` subclasses can also implement `getRefPoint` directly. Never create a front by repeating a point.
- **No reference.** A new problem may omit both methods. An existing implementation can return one `zeros(0,Prob.M(t))` per task. Use `HV` or `Spread` for compatible comparisons. To analyze an empirical set, mark its kind as `empirical`. It cannot enable standard IGD.
- **Both roles.** Keep the front in `getOptimum` and return the independent point from `getRefPoint`. New command-line runs preserve both roles in the saved problem descriptor. For older files missing the independent point, provide the original settings during analysis.

For a fixed-point-only class, change the superclass to `HVPointProblem` and update any explicit superclass constructor call. Use a point justified in the objective units of each task. A two-objective example with a common point follows.

```matlab
function points = getRefPoint(Prob)
    points = repmat({[1.1 1.1]},1,Prob.T);
end
```

A legacy MAT file with an applicable one-row point already supports `HV_RefPoint`, even when its function handles are empty. Leave **Load reference...** untouched to use those values. For an old archive with an ambiguous reference, supply a per-analysis override. For instance, `mto_metric(D,'HV_RefPoint','Reference',struct('HVPoint',[1.1 1.1]))` evaluates that point on a single two-objective problem without replacing archived scores. See [task-specific overrides and singleton fronts](References.md).

## Custom metrics

Set `IsRelative=true` when a score depends on competitors, pooled bounds, ranks or other repetitions. The [metric helper](../MTO/Metrics/README.md) takes this flag as its third argument. MToP recognizes older built-in names and preserves unmarked historical custom tables. Verify the original formula before comparing these scores across datasets.

## Verify the migration

Keep the old run and its parameters. Compare the objectives, constraints, evaluation counts, decisions and random stream under the same seed and budget. Also check the reference source and the set of participating runs. A successful class load alone cannot establish numerical equivalence. Use [replay](Reproducibility.md) when the necessary metadata is available.
