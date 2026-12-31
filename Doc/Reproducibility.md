# Experiment provenance and replay

`MTOData` remains the MAT variable for both interfaces. Existing Reps, Problems, Algorithms, Results, RunTimes and optional Metrics retain their native layouts. Loading a historical archive preserves its fields, including extensions, without assigning it a new version, random seed or evaluation history.

## Record new experiments

- GUI experiments, command-line runs and agent runs record `MTOData.Meta` by default. This includes positional calls to `mto` and `MTO_CMD`. For `[X,F,info] = mto_solve(...)`, see `info.Meta`.
- To omit the extra field in `mto_run`, `mto(...)` or `MTO_CMD(...)`, use the name-value form with `'SaveMeta',false` or `'Save_Meta',false`. Positional arguments keep their original order.
- In the GUI, `setpref('MToP','SaveMeta',false)` disables recording for future experiments. This preference persists across sessions. Use `setpref('MToP','SaveMeta',true)` to re-enable it.
- A specified seed uses Threefry and the same sequence for each problem and algorithm. Repetition r uses GlobalSeed + r − 1. The new interfaces default to 2333. Legacy calls retain their random default. GUI runs with **Rand Seed** unchecked keep an empty seed list.

| Schema 2 metadata | Interpretation |
| --- | --- |
| PlatformVersion, MATLABVersion, CreatedAt, RunMode | Platform release, MATLAB release, UTC creation time and execution interface |
| Environment | Computer architecture, MATLAB build, toolboxes and source checksums for base classes, common initialization, variation, selection and result sampling functions |
| Experiment | Names, classes, parameter keys and values, class file SHA-256, requested history count, parallel and decision flags. Matching scalar properties retain greater precision than GUI display strings. |
| Random | Generator and repetition seeds when known |
| History(p,a,r) | Actual stopping FE, checkpoint indices and recorded total or task-local FE for a problem, algorithm and repetition |
| MetricCache | Provenance for newly cached metrics, including the implementation, dependency, reference convention and applicable sampling state |
| Processing, Sources, SourceIndex, SourceAxes | Transformations, original metadata and source coordinates for mixed experiments |
| PartialDec, UnalignedDec | Decisions available for only some records or sampled independently of Obj and CV |

The saved `Problems` and `Algorithms` fields retain the experiment settings. The optional `Helpers` fields in `Meta.Experiment` record checksums for parent classes, private functions, shared operators, benchmark readers and native dependencies. The checks below use only the keys present in each archive. Keep the complete project, inputs, licenses and environment separately. Anonymous closures with the same text can capture different values. For external applications, record `Version` and `InputFiles`.

The [planar arm benchmark (PKACP)](../MTO/Problems/Real-world%20Applications/Planar%20Kinematic%20Arm%20Control%20Problem/PKACP.m) generates a task instance on first use and normally reuses its local `cvt_d*_nt*.mat` file. The optimization seed alone cannot recreate this instance. New runs with metadata store the two parameters of each task in `Meta.Experiment.Problems(i).TaskParameters`. Replay uses those values without reading or changing the local cache. Preserve the original cache for older runs that lack the parameters.

## Check and replay

In the GUI's **Data Process Module**, right-click a dataset and choose **View Metadata**. In MATLAB, use `mto_inspect` for a summary or `D = mto_load('Experiment.mat')` to read the saved fields. For merged files, the viewer reports the current problem, algorithm and repetition indices for each source, its processing steps and any replay limitations. For older files, check `isfield(D,'Meta')` before accessing `D.Meta`.

```matlab
info = mto_inspect('Experiment.mat');
disp(info.Sources);
[result, rerun] = mto_replay('Experiment.mat','Algorithms',1,'Reps',[1 3]);
disp(result.EnvironmentDifferences);
disp(result.Matched);
```

`mto_inspect` checks the recorded evidence without running an algorithm. `ReplayReady` is a preliminary check. Construction, installed code and resources must also be available. `Decisions` counts records with available decisions, including the subset held in `PartialDecisions` after a mixed merge. `RecordedFE`, `RecordedCheckpointFE` and `RecordedSeeds` count runs with a known stopping FE, recorded checkpoint coordinates and a known seed, respectively. Older top-level `StopFE`, `CheckpointFE` and `Seeds` are used when their dimensions match the records and newer values are absent. These fields alone cannot establish replay readiness.

`mto_replay` rebuilds catalog objects from numeric scalar settings and the three-element `F` and `CR` vectors of CMO-LKT. It uses the selected source's recorded seeds. Text choices and other vectors listed in `DefaultChecks` must agree with the installed defaults. All recorded parameter values are checked again before optimization begins. The replay never calls a problem handle saved in an archive. For an external application supply the [original registered factory](Applications.md#register-an-application-for-json). Only work with trusted MAT files. Loading classes or constructing problems can run project code.

For multi-objective problems, replay restores the selected source’s saved fronts and HV points after optimization. `ReferenceRestored` indicates that the saved settings differed from the live defaults. `ReferenceMatched` compares front types, coordinates and fixed points on the returned data. An empty value means there was no reference check. A failed check makes `Matched` false.

The comparison reports maximum absolute differences for Obj, CV and available Dec, plus recorded FE alignment. Exact agreement is the default. `Tolerance` is an absolute tolerance for values. Timing is excluded. A missing decision field is not evidence of decision equality. Review environmental differences even if a check passes. Stateful algorithms, parallel workers, third-party software, accelerators and simulation randomness can produce differences, especially when replaying a subset.

For sensitive simulations, use the original MATLAB release. In a four-input check of GTOP Rosetta, one identical input gave 293.1553 on R2024b and 285.9319 on R2026a. The original and updated data loaders agreed within each release. Check such differences before increasing the replay tolerance.

## Histories and transformations

Replay constructs a new solver. If your algorithm uses earlier generations, set [`KeepAllHistory = true`](Migration-1x.md#access-earlier-generations) in its constructor. An assignment on the original instance applies only to that object.

Ordinary runs record total FE at actual checkpoints. Task plots retain the platform convention of average FE per task (total divided by T). Task streams record local task evaluations independently. Their problem-level curves retain budget-based coordinates where a common measured clock is unavailable. Repeated coordinates and budget overshoot are valid. A decreasing, nonfinite or misaligned grid is unusable. Task plots try the task grid, the recorded total divided by the task count, then a budget estimate. A valid legacy total can replace a missing or unusable newer total. Historical files without aligned records keep the original plotting rule or their stored curve.

[Split and merge](Command-Line.md#combine-runs-across-versions) retain source coordinates across repeated operations. Parts split from the same recorded experiment can be recombined and replayed in a different order. If only some configurations match, inspect each returned group separately. Select one source at a time for replay. Missing seeds and evaluation counts stay unknown. Keep raw archives for replay after shortening or rounding histories. A reduction or rounding step that leaves a source unchanged preserves its replay eligibility. For an older transformation without source-level tracking, use the original archive.

Each source in `info.Sources` reports its known seeds and the numeric indices to use in the current dataset. This works even when two sources have the same display names. An empty `Selection` means the source needs to be divided into smaller rectangular blocks.

When present, `Meta.Sources{k}.SourceID` links parts of the same source saved in separate MAT files. MToP also checks the source settings before reuniting those parts. The ID is local to that processing history. Use file checksums to verify archive contents.

```matlab
info = mto_inspect('Merged.mat');
for source = info.Sources
    if ~source.Ready, continue; end
    args = namedargs2cell(source.Selection);
    comparison = mto_replay('Merged.mat',args{:});
    disp(comparison.Matched);
end
```

## Metric caches and path resolution

Absolute measurements are kept through compatible splits and merges even when the original implementation is absent or its checksum has changed. Different provenance records do not prove a shared implementation. MToP retains the measured values without attaching a single new code version or RNG state to a mixed calculation. Relative metrics must be recomputed on the new comparison set. Feasible rate is re-aggregated when repetitions change.

`Meta.PartialMetrics` is optional. It holds an absolute metric's original result, the covered problem, algorithm and repetition indices, and the recorded stamp when known. `mto_inspect` lists the metric names. Splitting out a complete range restores the original entry. A score table can be complete while only some sources have curves or Pareto populations. These plots and their source checksums are retained in the same blocks. Data already discarded by an older merge must be recovered from the source files. A normal request may fill gaps and reuse verified observations. The cache hit flag only indicates a complete hit.

Saved scores remain subject to reference checks at analysis time. Fixed HV records its actual points in the 1.x cache location. Versioned fixed HV and derived IGD calculations also record reference digests. Plot overlays contain verified fronts only. Use `'UseCache',false` to obtain a separate fresh calculation or `'ForceRecompute',true` to replace requested scores. Explicitly refreshing a base invalidates dependent entries that were left out. A [reference override](References.md) bypasses the original cache and preserves the archive. Monte Carlo HV depends on the analysis RNG and, in parallel, the worker streams.

Run `mto_doctor` to check toolboxes, name collisions and [native benchmark files](Command-Line.md#native-benchmarks). `Environment.SharedSHA256` covers the common execution path. Each selected class records its own operators and private helpers in `Helpers`. For a shared operator with a private folder, `Environment.PrivateSHA256` groups the files by an owner in that folder. Private names only have meaning within their owner’s folder. A record can include optional branches that a particular run did not call.

For installed problems and algorithms, MToP indexes names on the current path once per experiment. It follows identifiers in the selected source files, parent classes and task handles, including private helpers and optional branches. This provides a conservative list. Dynamically constructed names, external libraries and input data can require separate records. A matching digest cannot establish that every dependency was captured.

`mto_inspect` and `mto_replay` keep the full diagnostics in `EnvironmentDifferences`. A changed checksum alone does not trigger a GUI or Agent warning. Check `Matched`, `HistoryMatched` and the reported errors to assess a replay. Old records may omit some checksums.

Relative `InputFiles` for external applications are resolved when `mto_problem` is called. The recorded name and digest refer to that file even if the working directory changes before the run.

## Changes affecting earlier results

Loading an archive keeps its recorded values. A new run or a fresh metric calculation can differ for the following reasons.

- **Multi-objective references.** Earlier versions could display IGD from a lone HV point. Those values are ineligible for new comparisons. Check `mto_reference` before interpreting a historical score. An automatic report can select a different metric for such data.
- **Sensor coverage.** MOSCP2 now uses `[110 70]` for the default third and fourth tasks. The old point could only give zero volume there. Solver trajectories are unchanged. Recalculate fixed HV from the saved populations under [one common protocol](References.md#sensor-coverage-problems) for all competitors. Keep historical scores separate.
- **Random streams.** Seeded serial and parallel runs use Threefry. A seed alone cannot identify an earlier generator, the order of random draws or the solver revision.
- **Solver settings.** SaDE and TRADE now apply `LP` and `G1`. CEDE-DRL and VMCH apply their full parameter lists in display order. Earlier direct calls with nine and seven values, respectively, are still accepted.
- **Training and sampling.** CEDE-DRL and SSLT now call their own training and update functions regardless of path order. SSLT-GA samples the actual population. SSLT-GA and SSLT-DE bound the requested sample size by the available individuals.
- **Constraint learning.** CCEF-ECHT and CEDE-DRL now rank both populations together. The old row inputs gave two zero counts for populations of size two or larger. This can change weights and selection even at ordinary budgets. Rerun these algorithms for comparisons using the corrected rule. If the learning period yields no observations, these two solvers and CORCO issue `MToP:EmptyLearningPeriod` once per run and use the existing fallback weights without extra evaluations.
- **Constrained benchmarks.** CEC17-CSO 18 and 27 now compute the equality constraint separately for each candidate. The old batch shared a term from the first candidate. Feasibility and selection can change, so rerun all affected algorithms, including those using these tasks through another suite. CEC17-CSO 8 uses complete pairs for odd dimensions and keeps all coordinates in the objective. CEC20-RWCO 33 promotes single-precision inputs to double for the sparse system. Standard even-dimensional CSO 8 and double-precision RWCO 33 retain their previous calculations.
- **CMO-LKT.** The solver accepts three values each for `F` and `CR`, requires five equal niches with at least four individuals each, and bounds donor and mutation indices. The second task now evaluates and compares the mutant in its own niche. Results may differ even with the original defaults.
- **Benchmarks and analysis.** Rebuilt MEX binaries can introduce floating-point roundoff. Four-objective HV is exact, `Obj_MTS` handles nearly identical objectives, and [statistical comparisons](../MTO/Shared/Statistics/README.md) account for ties and failed runs. Use the same metric implementation, comparison set and test options for a new comparison.
