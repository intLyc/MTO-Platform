# MToP command-line API

Use MATLAB R2022b or later and the [platform requirements](../README.md#requirements). Start in the repository's `MTO` directory. Run `mto_setup` once per session. It adds the platform folders without opening a window, changing directories or saving the MATLAB path.

## Choose an interface

| Task | Entry point |
| --- | --- |
| Run in memory from configurations or objects | [mto_run](Applications.md#run-multiple-tasks-or-compare-algorithms) |
| Solve an application or evaluate a benchmark | [mto_solve, mto_problem, mto_bounds, mto_evaluate](Applications.md) |
| Analyze a numeric results array | [mto_result](Applications.md#analyze-values-from-an-external-optimizer) |
| Inspect Pareto fronts, HV points and metric eligibility | [mto_reference](References.md) |
| Discover, validate and execute JSON jobs | [mto_agent, mto_validate, mto_doctor](Agent.md) |
| Check or compile CEC benchmarks | [mto_doctor, mto_build_mex](#native-benchmarks) |
| Check archived results and reconstruct a selected run | [mto_inspect, mto_replay](Reproducibility.md) |
| Launch the GUI or run older scripts | [mto, MTO_CMD](#existing-entry-points) |

## Run options

`mto_run` returns a dataset in memory. Set `Reps` to change the number of repetitions (default 1). `Verbose` and `Overwrite` default to false. Both spellings below work for the same option. Use one spelling per setting in each call or request.

| Recommended | Existing name | `mto_run` default | Purpose |
| --- | --- | --- | --- |
| `Parallel` | `Par_Flag` | `false` | Run repetitions in parallel. |
| `ResultsNum` | `Results_Num` | `50` | Request a number of checkpoints per run. |
| `SaveDec` | `Save_Dec` | `false` | Record decision variables. |
| `SaveMeta` | `Save_Meta` | `true` | Record settings, seeds and provenance. |
| `SaveName` | `Save_Name` | empty | Write a MAT file at the specified path. |
| `GlobalSeed` | `Global_Seed` | `2333` | Set the first repetition's seed. |

Each repetition uses the next integer seed, up to `2^32-1`. Validation rejects an out-of-range sequence or a file blocking a parent directory of `SaveName` before optimization starts.

The [original runner](#existing-entry-points) keeps its positional order and now records metadata by default. `mto_validate` accepts both sets of fields. Returned `plan.Options` keys retain the existing spellings. `mto_solve` accepts `ResultsNum`, `SaveName` and `GlobalSeed` for a single run. [JSON actions](Agent.md#discover-check-and-execute) list their accepted fields separately.

Built-in and custom algorithms default to `KeepAllHistory = false`. In this mode, `ResultsNum` also limits the checkpoints held during a run, including decisions when `SaveDec` is enabled. Stream solvers can retain all batches when final task budgets are unknown. The current population, solver state and completed runs still require memory.

If a solver or callback needs earlier generations, set `a.KeepAllHistory = true` on the algorithm object before passing it to `mto_run`. This property affects in-memory history only. See [Access earlier generations](Migration-1x.md#access-earlier-generations) for examples using objects and classes selected by name.

To avoid a persistent platform path in an external project, add just the absolute `MTO/CommandLine` directory. Discovery, execution and analysis functions temporarily enable the platform. For repeated calls, use `mto_setup` once to avoid repeated path changes.

For parallel runs, make the same MToP installation and benchmark data accessible to each worker. MToP temporarily adds missing paths on process workers and restores them after the job. Worker timing uses seconds per repetition and excludes pool startup. Use a process pool for native benchmarks and third-party libraries that require separate processes.

`mto_validate` and `mto_run` call the [optional checks](Migration-1x.md#optional-extension-methods) supplied by a problem and solver. For a small pilot, account for the number of distinct parents, possible transfer branches and actual weight vectors. For example, MOEA/D needs at least 11 generated vectors when selecting two neighbors locally. A successful check still requires working dependencies and a valid objective.

## Run a small experiment

The following example creates a new temporary directory, runs two algorithms on one two-task problem and saves a report. The small budget is for checking the workflow.

```matlab
mto_setup();
out = tempname;
mkdir(out);
p = CEC17_MTMO1_CI_HS();
p.N = 16;
p.maxFE = 192;
file = fullfile(out, 'Comparison.mat');
D = mto({NSGA_II(), MO_MFEA()}, {p}, 'Reps', 3, 'ResultsNum', 5, ...
    'SaveDec', false, 'GlobalSeed', 2333, 'SaveName', file);

[report, D] = mto_report(D, 'Metrics', {'IGD','HV'}, ...
    'Show', 'Mean&Std', 'Test', 'Wilcoxon Signed-rank (Holm)', ...
    'Base', 'MO-MFEA', 'Formats', {'tex','xlsx','csv'}, ...
    'Plots', {'Convergence','Pareto'}, 'Mode', 'Log Range', ...
    'FigureFormats', {'pdf','png'}, 'Visible', 'off', 'OutputDir', out);
disp(report.Files);
mto_save(D, fullfile(out, 'WithMetrics.mat'));
```

To analyze an existing run, pass its filename to `mto_report` or use `D = mto_load(file)`. Automatic reports choose Obj for single-objective problems. For multi-objective data they choose the first metric available across all tasks in the order IGD, HV_RefPoint, HV. Inspect `report.Reference.Reason` for the choice. An automatic report for a mixture of single- and multi-objective problems produces two tables. `report.ProblemIndices{i}` maps table `i` to the original problems, in order. Reference settings use the original indices. The second output stays unchanged because a group score covers only part of the dataset. An explicit unsupported request fails before scoring.

### Running from a shell or an agent

Run this from `MTO` with a valid single-objective file. Use a fresh output directory or explicitly request replacement.

```sh
matlab -batch "mto_setup; r = mto_report('Comparison.mat','Metrics','Obj','Test','Friedman (mean)','OutputDir','Results'); disp(r.SummaryFile)"
```

Read `Summary.json` for the metric order, cache hits, table contents, statistical results, absolute output paths and skipped plots. Nonfinite numeric values are JSON nulls. `Report.mat` contains the MATLAB variable `report` with the original numeric values. Both files describe the analysis. Save the second output separately with `mto_save` to retain populations and metric caches in a GUI-readable file.

- `Tables/` contains the requested GUI-style tables. The default format is CSV. LaTeX exports treat row and column labels as plain text, escaping characters such as `_`, `&` and `%`. The generated table uses `booktabs` and `xcolor` with the `table` option.
- `Statistics/` contains numeric CSVs when a test returns statistics. The Test menu defaults to `None` in tables and reports.
- `Figures/` contains the requested plots. Reports default to no plots, hidden rendering, and PDF when plots are requested. The report records unavailable plots in `Skipped`. A direct request for an unsupported plot raises an error.
- Errors propagate to MATLAB batch jobs. `mto_report` checks the destinations of all requested tables, statistics and available plots before writing the first file. Existing files are protected by default. Pass `'Overwrite',true` to replace the requested files. For an existing XLSX workbook, this replaces the entire first worksheet and keeps the other sheets. A later disk or rendering failure can still leave individual files behind. Use a new directory for each job.

## Existing entry points

`mto` still launches the GUI. `mto(algorithms,problems,...)` and [`MTO_CMD`](../MTO/CommandLine/MTO_CMD.m) still accept positional arguments and name-value pairs. The runner moved from `MTO/GUI` to `MTO/CommandLine`. Use `mto_setup` or add the complete platform tree. Use single-quoted option names for the legacy runner. It retains its original save behavior, including overwriting `MTOData.mat` by default. The `mto` entry point changes the current directory to `MTO`, so use an absolute `SaveName` in automation.

```matlab
% Equivalent argument orders. Choose one call and supply your own output path.
D = mto({MFEA(),MFDE()}, {CMT1()}, 3, false, 50, false, file, 2333);
D = MTO_CMD({MFEA(),MFDE()}, {CMT1()}, 'Reps', 3, 'Parallel', false, ...
    'ResultsNum', 50, 'SaveDec', false, 'SaveName', file, 'GlobalSeed', 2333);
```

The runner uses Threefry with seed `GlobalSeed + rep - 1`. For paired tests keep repetitions aligned when merging datasets. Both calls above add [`MTOData.Meta`](Reproducibility.md) by default. Inspect `D.Meta.Random.Seeds` and `D.Meta.History(1,1,1)` for the seeds and the first run's evaluation counts. Existing parameters remain in `D.Algorithms(i).Para`. If a script requires the original field list, use the name-value form with `'SaveMeta',false` or `'Save_Meta',false`.

The GUI has a separate [metadata preference](Reproducibility.md#record-new-experiments). Loading an archive never assigns it new seeds.

## Discover available classes

```matlab
A = mto_list('Algorithms', 'Task','Many-task', 'Objective','Single-objective', 'Year',2026);
P = mto_list('Problems', 'Task','Multi-task', 'Stream',true);
M = mto_list('Metrics', 'Objective','Multi-objective');
[info, algo] = mto_info('MFEA','Algorithms');
disp(info.Parameters);
disp(info.ParameterSchema);
algo.RMP = 0.5;
```

Unfiltered lists include all labeled entries. Results expose `Name` (internal), `DisplayName`, `Year`, `Labels` and `File`. Algorithm and problem filters use the same label matching and natural order as the GUI. Select `Single-task`, `Multi-task` or `Many-task` and `Single-objective`, `Multi-objective` or `Many-objective`. Unspecified task and objective categories accept all values. When filtering algorithms or problems, `Constrained`, `Competitive` and `Stream` default to false. Year can also be used alone. Use `'Unknown Year'` for missing years.

`mto_list` reads file headers only. `mto_info` constructs the selected algorithm or problem to obtain its parameters. Some problem constructors load data or require additional software. Specify the category to limit the search. To edit a returned object, use its public properties or the existing `getParameter` and `setParameter` methods.

`ParameterSchema` describes each archived `Key`, its display `Label`, accepted `Aliases`, `Type`, `Default` and enumerated `Options`. Use one name per setting. For example, `mto_problem('CEC17_SO1','Parameters',struct('Dimensions',10,'PopulationSize',16,'maxFE',128))` is equivalent to selecting `Dim`, `N` and `maxFE` individually. Passing the same setting twice raises `MToP:DuplicateParameter`. See [stable keys in extensions](Migration-1x.md#keep-parameter-names-stable).

## Native benchmarks

Use the problem classes or `mto_evaluate` from your application directory. MToP resolves benchmark inputs relative to its installation. This includes the trajectory optimization MAT files and CEC data used by WCCI20-MTSO, Competitive-CPLX, CEC17-SO, MaT-CEC17-SO and CEC22-SO.

```matlab
diagnostics = mto_doctor();
disp(diagnostics.Mex);
files = mto_build_mex();  % Compile only missing binaries for this platform
```

Each `Mex` entry reports the source, binary, data directory and any resolution error. `LegacyPaths` identifies older bundled binaries that depend on a particular working directory. MToP checks their input files, changes folders for that call and restores the caller's folder. Use the platform interface for those binaries. Newly compiled binaries locate data next to the MEX file.

Compilation requires a configured C++ compiler and write access to the benchmark directory. Use `mex -setup C++` to select a compiler if necessary. To replace a binary explicitly, call `mto_build_mex('cec14_func')`, `mto_build_mex('cec17_func')` or `mto_build_mex('cec22_test_func')`. Use `mto_build_mex('all')` to rebuild all three. Run `mto_doctor` again before the experiment.

## Load, transform and save data

```matlab
D = mto_load(file);
parts = mto_process('Split', D, 'Algorithms');
[combined, changes] = mto_process('Merge', parts, 'Algorithms');
short = mto_process('Reduce', combined, 30);
rounded = mto_process('Precision', short, -4);
mto_save(rounded, fullfile(out,'Reduced.mat'));
```

The GUI and command line read the MATLAB variable `MTOData`. Both write a temporary file in the destination directory and check that the expected variables are present before replacing the target. The writer uses MAT v7.3 for payloads of at least 2 GiB and retries in that format if the default writer omits a variable. Allow space for both the previous file and the temporary copy. Loading still requires enough memory for all of `MTOData`. Keep source files separate from processed results.

### Combine runs across versions

Append repetitions in input order. A full match returns one `MTOData` structure. A partial match returns a cell array of complete datasets. Each input record appears once. Unmatched runs stay in separate groups without artificial values for missing combinations.

```matlab
[old, layout] = mto_load('Earlier.mat');
recent = mto_load('Recent.mat');
[mixed, changes] = mto_process('Merge', {old, recent}, 'Reps', 'PreserveHistory', true);
disp(changes.Groups);
if ~iscell(mixed), mixed = {mixed}; end
for k = 1:numel(mixed)
    mto_save(mixed{k}, fullfile(out, sprintf('Combined-%d.mat',k)));
end
runs = mto_process('Split', mixed, 'Reps');
again = mto_process('Merge', runs, 'Reps', 'PreserveHistory', true);
```

| Merge axis | What MToP matches on the other axes |
| --- | --- |
| `Problems` (1) | Algorithm names and settings, then repetition positions |
| `Algorithms` (2) | Problem names and settings, then repetition positions |
| `Reps` (3) | Problem and algorithm names and settings |

Matches follow the first contributing file's order. Name matching tolerates case and hyphen/underscore differences. Repeated entries match one occurrence at a time. MToP compares known classes, parameters, task instances and application details. If a previous merge has no common settings, MToP checks the original sources again. Check that older files with missing settings describe the intended experiments.

For example, merging algorithms with 20 and 30 repetitions combines 20 and keeps the other 10 separately. Within each matched group, when a complete list of unique seeds matches all or part of the longer list, MToP aligns those seeds even if the order differs. All selected records of a repetition must agree. Seeds must be integers from 0 through 2^32 − 1. Seed mismatches never block a merge. Missing, repeated, unrelated or partially overlapping lists keep their recorded order. Verify the pairing before a signed-rank test.

`changes.Groups(k)` reports input indices, per-input selections and the output shape. Pass earlier groups directly to any operation. Nested cell arrays are processed in order. Split returns a flat list of parts, and `InputIndex` maps each part to its input group.

The default merge matches **Use shortest** in the GUI and samples each group down to its shortest history. Splitting later cannot recover discarded checkpoints. Use `'PreserveHistory',true` in MATLAB or `"PreserveHistory":true` in an agent merge to keep each run's original history. When plotting unequal histories, shorter curves repeat their final point for display. `Reduce` retains the last checkpoint when requesting one sample. `Precision` rounds only `Obj` and `CV` to multiples of 10 raised to the supplied exponent.

- `layout.HistoryLengths` and `layout.DecisionLengths` report the CV and decision lengths per record. `VariableReps` flags uneven repetition lengths. `UnalignedDec` identifies independent decision histories that are preserved without guessing the checkpoint mapping.
- `layout.FinalObjectiveOnly` marks older multi-objective records with a final population and a longer CV history. Reading preserves both. Fresh Pareto metrics for a dataset containing these records compare final populations using the last CV. Existing cached curves remain available.
- `changes.Downsampled`, `PartialDec`, `UnalignedDec`, `DroppedDec` and `DroppedMetrics` describe processing. If any input omits `Dec`, the merged `Results` omits it as before and `DroppedDec` is true when a field was removed. `Meta.PartialDec` holds the available decisions. A split restores `Results.Dec` when every record in that part had the field.
- In mixed files, `Meta.SourceIndex` maps records to `Meta.Sources`. Per-source settings and conflicting custom fields stay with their source. A split belonging to one source exposes the applicable seeds and settings. Unknown values remain unknown.
- The processor accepts a repetition vector or a problem-by-algorithm-by-repetition array in `Seeds`, `Meta.Seeds` or `Meta.Random.Seeds`. The processor also recognizes `StopFE`, `ObservationChecked` and `CheckpointFE` with matching result axes. It samples the fourth axis of `CheckpointFE` with the recorded results. Custom fields with unknown axes are preserved as supplied.
- Split, Merge and Reduce preserve absolute scores with compatible axes, including historical `HV_RefPoint` measurements. Relative scores depend on the comparison set and must be recalculated. Repetition summaries such as `FR` are recomputed when repetitions change. Precision refreshes affected scores where possible and keeps absolute measurements on unchanged records. After rounding, a metric in both `DroppedMetrics` and `PartialMetrics` lost some scores and still has usable blocks.
- When only some inputs contain a metric, `info.PartialMetrics` lists the saved blocks in `Meta.PartialMetrics`. A split covering measured runs restores their entries. Even with a complete table, some sources may have no curves or Pareto populations. In that case the available plots stay in the partial blocks until the corresponding rows, algorithms or repetitions are selected. A normal metric request can complete missing cells while retaining verified values. `info.DroppedMetrics` reports discarded entries. A retired metric with a complete, unambiguous cache can still be selected by its saved name. Filling missing values requires the implementation. For an old custom table with no `IsRelative` flag, MToP preserves the observations. If the custom calculation uses competitors or other runs, mark it relative before processing.
- After mixing history lengths, MToP samples the measured part of each curve. Repeated final values used to display shorter histories are excluded from subsequent sampling.
- For the same MOSCP or MOSCP2 task configuration, MToP recognizes the [historical and corrected defaults](References.md#sensor-coverage-problems). When algorithms or repetitions span both, `HV_RefPoint` uses the corrected point for every competitor. Source scores stay in `Meta.PartialMetrics`. The optional `Meta.LegacySensorHV` mask follows `Results` so a split can restore the original points and scores. Other explicit point differences keep separate groups.

## Compute metrics and build a table

Use `[refs, info] = mto_reference(D)` to inspect each task before analysis. Standard IGD and its derivatives require known fronts. A fixed point can support `HV_RefPoint` alone. For an analysis override, pass `'Reference',spec` to `mto_metric`, `mto_report` or `mto_preview`. The original dataset and its caches stay unchanged even with `ForceRecompute`. See [individual tasks, JSON and coverage diagnostics](References.md).

```matlab
[R, D, hit] = mto_metric(D, 'IGD', 'Parallel',false);
T = mto_table(R, 'Show','Mean&Std', 'Format','%.4e (%.2e)', ...
    'Test','Wilcoxon Signed-rank (Holm)', 'Base','MO-MFEA', 'Highlight','Best&Worst');
S = mto_stats(R, 'Test','Friedman (mean)', 'Base',1);
disp(T.DisplayData);
disp(S.MeanRanks);
mto_export(T, fullfile(out,'Table.tex'));
mto_export(R, fullfile(out,'IOH.csv'), 'Type','IOHanalyzer', 'Data',D);
```

A single metric name returns a metric result with an extra `Name` field. A list returns a cell array in the same order. The second output retains the GUI cache schema. Use `'UseCache',false` to ignore saved metrics and leave the original cache unchanged. Use `'ForceRecompute',true` with caching enabled to refresh the requested entries. Refreshing a base drops unrefreshed dependants. In versioned runs and explicit refreshes, requested bases are evaluated before their derived metrics. For legacy runs request bases first to reuse their results. `Reps` displays repetition counts without adding a cache entry.

Compute metrics on the full experiment before choosing plot rows or algorithms. Relative metrics such as HV depend on the comparison set. HV uses Monte Carlo sampling for five or more objectives. Reuse the same result for every view of a comparison. Competitive front metrics require comparable objective dimensions across tasks. See the [metric implementation notes](../MTO/Metrics/README.md).

| Option | Values |
| --- | --- |
| `Show` | `Mean` (default), `Mean&Std`, `Std`, `Median`, `Best`, `Worst` |
| `Format` | GUI defaults are `%.4e`, `%.4e (%.2e)` for Mean&Std and `%.2e` for Std |
| `Base` | Algorithm name or one-based column index, default 1 |
| `Test` | `None`, `Wilcoxon Rank-sum`, `Wilcoxon Signed-rank`, either Wilcoxon option with ` (Holm)`, `Friedman (mean)`, `Friedman (all reps)` |
| `Highlight` | `None`, `Best`, `Best&Worst` (default) |

`T.Data` holds unrounded display values, `T.DisplayData` includes the GUI symbols and summary rows, and `T.Statistics` holds numeric test results. `mto_stats` alone defaults to Wilcoxon Rank-sum. Significance uses individual repetitions. The displayed statistic determines direction, using the mean for Mean&Std. Signed-rank pairs by repetition index. The two Wilcoxon Holm options adjust against the baseline separately within each row. See the [statistical conventions](../MTO/Shared/Statistics/README.md) for ties, failed runs and Friedman blocks.

The file extension selects CSV, XLSX or TeX. As in the GUI, CSV and XLSX contain formatted text with headers, while TeX highlights best cells. IOHanalyzer CSV requires convergence data. The export omits padding added for unequal history lengths and retains repeated FE values recorded in a run. `Run_Time` has no history and `FR` already summarizes repetitions.

## Plot and preview

```matlab
[figs, files] = mto_plot(R, 'Convergence', 'Rows',1:2, 'Algorithms',{'NSGA-II','MO-MFEA'}, ...
    'Mode','Log Range', 'Split',false, 'Visible','off', 'Save',fullfile(out,'Combined.pdf'));
delete(figs);
mto_plot(R, 'Pareto', 'Cells',[1 1; 1 2], 'Visible','off', 'Save',fullfile(out,'Front.png'));
mto_preview(D, 'Convergence', 'Problem',1, 'Algorithm',2, 'Rep',1);
mto_preview(CMT1(), 'Tasks Figure (1D Unified)', 'Samples',50);
```

- `Rows` and `Algorithms` accept names or indices. Metric rows may represent tasks or whole problems. Use `Cells` for an explicit list of row and column pairs. Combined plots use the first selected row's legend. Split plots with multiple selected rows append `-rowN` to filenames.
- Convergence modes are `Log`, `Log Type2`, `Log Range`, `Normal` and `Norm Range`. The mean omits missing scores at each checkpoint. Range modes require at least two observations for a confidence band. Pareto plots use the run in the middle of the sorted metric values, including the lower middle for an even number of runs. For a direct result such as `IGD(D)`, supply `'Metric','IGD'` when drawing convergence.
- `Save` accepts one path or a list of PNG, PDF, EPS and FIG paths. The two standalone drawing functions default to visible windows. With `'Visible','off'` and no output arguments, they release their own figures. If you request handles, call `delete(figs)` after use.
- Test previews accept `Convergence` and `Pareto Front` on saved data. The latter requires two objectives per task. A live problem supports `Tasks Figure (1D Unified)`, `Tasks Figure (1D Real)`, `Tasks Figure (2D Unified)`, `Tasks Figure (2D Real)` and `Feasible Region (2D)`. These views re-evaluate problem slices.

For complete examples see [cmd_examples.m](../MTO/cmd_examples.m).
