# Experiment provenance and replay

`MTOData` remains the MAT variable for both interfaces. Existing Reps, Problems, Algorithms, Results, RunTimes and optional Metrics retain their native layouts. Loading a historical archive preserves its fields, including extensions, without assigning it a new version, random seed or evaluation history.

## Record new experiments

- `mto_run`, `mto_solve` and agent runs record metadata by default. For `mto_run`, use `'Save_Meta',false` to omit it.
- Legacy positional calls retain their field layout. For legacy name-value calls use `'Save_Meta',true`. The GUI setting `setpref('MToP','SaveMeta',true)` persists across sessions. Disable it with `setpref('MToP','SaveMeta',false)`.
- A specified seed uses Threefry and the same sequence for each problem and algorithm. Repetition r uses Global_Seed + r − 1. The new interfaces default to 2333. Legacy calls retain their random default. GUI runs with the seed control off keep an empty seed list.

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

Existing experimental settings still live in Problems and Algorithms. `Environment.SharedSHA256` records a common set of platform files, including some that a particular solver may never call. This is a diagnostic check. Preserve the full source code, external inputs, licenses, environments and project configuration separately. Anonymous closures with the same text can capture different values. Record an application Version and InputFiles and verify the model inputs before rerunning.

The [planar arm benchmark (PKACP)](../MTO/Problems/Real-world%20Applications/Planar%20Kinematic%20Arm%20Control%20Problem/PKACP.m) generates a task instance on first use and normally reuses its local `cvt_d*_nt*.mat` file. The optimization seed alone cannot recreate this instance. New runs with metadata store the two parameters of each task in `Meta.Experiment.Problems(i).TaskParameters`. Replay uses those values without reading or changing the local cache. Preserve the original cache for older runs that lack the parameters.

## Check and replay

```matlab
info = mto_inspect('Experiment.mat');
disp(info.Sources);
[result, rerun] = mto_replay('Experiment.mat','Algorithms',1,'Reps',[1 3]);
disp(result.EnvironmentDifferences);
disp(result.Matched);
```

`mto_inspect` checks the recorded evidence without running an algorithm. `ReplayReady` is a preliminary check. Construction, installed code and resources must also be available. `Decisions` counts records with available decisions, including the subset held in `PartialDecisions` after a mixed merge. A historical archive can remain useful for tables and plots even if it cannot be replayed.

`mto_replay` rebuilds catalog objects from numeric scalar settings and the three-element `F` and `CR` vectors of CMO-LKT. It uses the selected source's recorded seeds. Text choices and other vectors listed in `DefaultChecks` must agree with the installed defaults. All recorded parameter values are checked again before optimization begins. The replay never calls a problem handle saved in an archive. For an external application supply the [original registered factory](Applications.md#register-an-application-for-json). Only work with trusted MAT files. Loading classes or constructing problems can run project code.

The comparison reports maximum absolute differences for Obj, CV and available Dec, plus recorded FE alignment. Exact agreement is the default. `Tolerance` is an absolute tolerance for values. Timing is excluded. A missing decision field is not evidence of decision equality. Review environmental differences even if a check passes. Stateful algorithms, parallel workers, third-party software, accelerators and simulation randomness can produce differences, especially when replaying a subset.

For sensitive simulations, use the original MATLAB release. In a four-input check of GTOP Rosetta, one identical input gave 293.1553 on R2024b and 285.9319 on R2026a. The original and updated data loaders agreed within each release. Check such differences before increasing the replay tolerance.

## Histories and transformations

Ordinary runs record total FE at actual checkpoints. Task plots retain the platform convention of average FE per task (total divided by T). Task streams record local task evaluations independently. Their problem-level curves retain budget-based coordinates where a common measured clock is unavailable. Repeated coordinates and budget overshoot are valid. Historical files without aligned records keep the original plotting rule or their stored curve.

[Split and merge](Command-Line.md#combine-runs-across-versions) retain source coordinates across repeated operations. Parts split from the same recorded experiment can be recombined and replayed in a different order. If only some configurations match, inspect each returned group separately. Select one source at a time for replay. Missing seeds and evaluation counts stay unknown. Keep raw archives for replay after shortening or rounding histories.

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

Historical caches are read as saved. Use `'UseCache',false` for a separate fresh calculation or `'ForceRecompute',true` to update requested entries. An explicit base refresh invalidates unrefreshed dependants. Incompatible versioned caches and relative metrics are discarded during merges. Recompute relative metrics on the entire comparison set. Serial Monte Carlo HV depends on the random stream. Parallel Monte Carlo also depends on worker streams.

Run `mto_doctor` to check toolboxes, name collisions and [native benchmark files](Command-Line.md#native-benchmarks). For selected algorithms and native benchmarks, `Experiment` also records checksums of the helpers or MEX binaries used by the run. A different checksum is a reason to check the implementation and compare numerical results.

## Changes affecting earlier results

Loading an archive keeps its recorded values. A new run or a fresh metric calculation can differ for the following reasons.

- **Random streams.** Seeded serial and parallel runs use Threefry. A seed alone cannot identify an earlier generator, the order of random draws or the solver revision.
- **Solver settings.** SaDE and TRADE now apply `LP` and `G1`. CEDE-DRL and VMCH apply their full parameter lists in display order. Earlier direct calls with nine and seven values, respectively, are still accepted.
- **Training and sampling.** CEDE-DRL and SSLT now call their own training and update functions regardless of path order. SSLT-GA samples the actual population. SSLT-GA and SSLT-DE bound the requested sample size by the available individuals.
- **CMO-LKT.** The solver accepts three values each for `F` and `CR`, requires five equal niches with at least four individuals each, and bounds donor and mutation indices. The second task now evaluates and compares the mutant in its own niche. Results may differ even with the original defaults.
- **Benchmarks and analysis.** Rebuilt MEX binaries can introduce floating-point roundoff. Four-objective HV is exact, `Obj_MTS` handles nearly identical objectives, and [statistical comparisons](../MTO/Shared/Statistics/README.md) account for ties and failed runs. Use the same metric implementation, comparison set and test options for a new comparison.
