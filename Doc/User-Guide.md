# 🧭 MTO Platform User Guide

[→ 中文指南](./User-Guide-CN.md)

[![](https://img.shields.io/badge/Matlab-%3E%3DR2022b-blue)](#)
[![](https://img.shields.io/badge/License-Academic-green)](#)

## Quick Start

### Run MTO Platform

From the `MTO` directory, run [`mto`](../MTO/mto.m) to open the GUI. For the MATLAB API, run [`mto_setup`](../MTO/mto_setup.m) once per session. Open [`cmd_examples.m`](../MTO/cmd_examples.m) to run individual examples. The [command-line guide](./Command-Line.md) covers batch reports, plots, tests, exports and data processing.

Use the [JSON interface](./Agent.md) for automation and the [application API](./Applications.md) for function handles, bounds and constraints. [Verify a saved run](./Reproducibility.md) or try this example in memory.

```matlab
mto_setup();
p = struct('Name','CMT1','N',16,'maxFE',384);
D = mto_run({'MFEA','MFDE'},p,'Reps',3,'GlobalSeed',2333);
check = mto_replay(D,'Algorithms',1,'Reps',1);
disp(check.Matched);
```

Use [run options](Command-Line.md#run-options) such as `Parallel` and `GlobalSeed` in new scripts. Existing calls using `Par_Flag`, `Global_Seed` or positional arguments still work. Keep the existing property names in custom subclasses. If a solver or callback reads earlier generations, [enable full history](Migration-1x.md#access-earlier-generations) in its constructor.

```matlab
mto({MFEA, MFDE},{CMT1, CMT2})
mto({MFEA, MFDE},{CMT1, CMT2}, 5, true, 100, false, 'MTOData.mat', 2333)
mto({MFEA, MFDE},{CMT1, CMT2}, 'Reps', 5, 'Parallel', true)
```

These calls include `MTOData.Meta` by default. To omit it for a single experiment, use the name-value form with `'SaveMeta',false`.

### Add Your Algorithm

1. Inherit the **Algorithm.m** class in the `Algorithms` folder.
2. Implement the method:

```matlab
function run(Algo, Prob)
```

3. Add labels in the second line:

```
<Multi-task/Many-task/Single-task> <Multi-objective/Single-objective> <None/Competitive/Constrained>
```

4. Refer to `MFEA` or `MO-MFEA` implementations for guidance.

The existing `Evaluation` and `notTerminated` methods remain extension points. New implementations can use `evaluatePopulation` to evaluate normalized decisions and `recordAndCheckProgress` to record the generation and test termination. `hasEvaluationBudget` only checks the total FE limit. MToP 2.0 keeps deprecated 1.x helpers in [Compatibility](../MTO/Compatibility/). These names will be removed in a future release. Run `mto_setup()` after updating and use the [migration table](Migration-1x.md#shared-functions) to replace them.

Inspect `ParameterSchema` from `mto_info` before passing named settings. A class can use `ParameterKeys` to keep stable keys when editing its labels. In a batch edit, an explicit `maxFE` takes precedence over the budget derived from a change in dimension. Omitting it keeps the problem's automatic rule.

### Add Your Problem

1. Inherit [Problem](../MTO/Problems/Problem.m) in the `Problems` folder.
2. Initialize the object's task properties in this method.

```matlab
function setTasks(Prob)
```

3. Add labels in the second line.

```
<Multi-task/Many-task/Single-task> <Multi-objective/Single-objective> <None/Competitive/Constrained>
```

4. See `MTMO_Instance1` for an example. A multi-objective problem can supply a known front in `getOptimum`, a fixed HV point in `getRefPoint`, both or neither. See [upgrading a 1.x class](Migration-1x.md).

### Add Your Metric

1. Create a function in `MTO/Metrics` with the signature `result = MetricName(MTOData, varargin)`.
2. Use the applicable catalog tags on the second line. Follow `Obj.m` or `IGD.m` and the [metric implementation guide](../MTO/Metrics/README.md).

### Choose a reference

For historical data with valid saved points, choose **HV-RefPoint** directly. Empty function handles do not require a separate reference file. A fixed-point-only problem can inherit `HVPointProblem` and implement `getRefPoint` once.

For a standard four-task MOSCP2 archive, **Load reference...** accepts [MOSCP2-Reference.json](Examples/MOSCP2-Reference.json) to recalculate fixed HV from saved populations. It sets T3 and T4 to `[110,70]` and leaves the first two tasks unchanged. [New experiments](References.md#sensor-coverage-problems) already use these points.

Test selects IGD when every task has a known front, fixed-point HV when all points are usable, and pooled HV otherwise. Population plots remain available without a known front. In Experiment, the performance metric menu filters unsupported metrics even after loading an old cache. Use **Set HV point...**, **Load reference...** or **Clear reference** for analysis settings. Saved data retains its archived reference. See [examples and diagnostics](References.md).

---

## Modules

### 1. Test Module

<img src="./ReadmeFigure/MTO-Platform%20Test%20Module.png" width="300px">
<img src="./ReadmeFigure/MTO-Platform%20Test%20Module%202.png" width="300px">
<img src="./ReadmeFigure/MTO-Platform%20Test%20Module%203.png" width="300px">
<img src="./ReadmeFigure/MTO-Platform%20Test%20Module%204.png" width="300px">

<img src="./ReadmeFigure/Test-Problem.png" width="600px">
<img src="./ReadmeFigure/Test-Parameter.png" width="600px">

* **Algorithm selection:** select and open an algorithm to modify parameters (double-click).
* **Problem selection:** select and open a problem to modify parameters.
* **Run** — Filters change the available choices. Choosing an item updates its parameter tree. **Start** uses the two loaded trees, so you can keep a single-task algorithm while choosing a multi-task problem.
* **View figures:**

  * 1D Task Figure (normalized / real)
  * 2D Task Figure (normalized / real)
  * 2D Feasible Region
  * Convergence plot
  * Pareto Front

### 2. Experiment Module

<img src="./ReadmeFigure/MTO-Platform%20Experiment%20Module.png" width="300px">
<img src="./ReadmeFigure/MTO-Platform%20Experiment%20Module%202.png" width="300px">
<img src="./ReadmeFigure/MTO-Platform%20Experiment%20Module%203.png" width="300px">

<img src="./ReadmeFigure/Exp-Flow.png" width="600px">

1. **Parameters:**

   * Repetitions: number of independent runs
   * Data Length: convergence data length
   * Save Dec: save decision variables flag
   * Parallel: parallel execution flag

2. **Algorithm selection:**

   * Double-click one algorithm or select several and click **Add**. Right-click a loaded algorithm to **Move Up** or **Move Down**.
   * Expand and double-click to edit parameters or algorithm names
   * Multi-selectable; right-click to select all

3. **Problem selection:**

   * Double-click one problem or select several and click **Add**. Right-click loaded problems to reorder them or edit shared parameters.
   * Expand and double-click to edit parameters or problem names
   * Multi-selectable; right-click to select all

4. **Start / Pause / Stop**

   * Click **Start** to run experiments
   * **Pause** and **Resume** to control running
   * **Stop** to terminate

5. **Table Statistics:**

   * Display metrics and draw convergence plots / Pareto front
   * Use **Metric** to select a score and **Format** to set display precision. **Summary** offers Mean, Mean&Std, Std, Median, Best and Worst.
   * Choose Wilcoxon, Friedman or None under **Stat. test**. **Baseline** selects the comparison algorithm and **Highlight** controls which values are marked.
   * Wilcoxon tests use individual runs to assess significance. For significant results, `+` and `-` indicate a better or worse table statistic than Base, respectively. The comparison uses values before formatting and the mean for Mean&Std. Ties and non-significant results show `=`. Undefined tests have no symbol.
   * The second row shows the data source. Hover over the filename for its full path. `stored metric` indicates a saved score. `reference override` indicates a reference chosen for this analysis.
   * Convergence plots use the same mean as the table, omitting missing scores at each checkpoint. Confidence bands require at least two valid observations per checkpoint.
   * Click **Export** to export a table. With **Save Dec** enabled during the run, **Best Dec/PopDecs (mat)** exports the decisions of the best measured run per row. The selected metric determines whether to minimize or maximize. Choose a metric with individual scores for each run. FR summarizes all repetitions. If the final population size was recorded, the export excludes padding. When some rows have no finite score, choose **Continue** to leave their cells empty. If all rows lack finite scores, no file is written.
   * Select the table cells again after changing metrics or loading data. For a score-only archive, MToP tries to reconstruct missing plots from the recorded results. If it cannot verify the scores, it keeps the table and explains why the plot is unavailable.

6. **Read / Save Data**

   * Click **Save Data** to store experiment results. For large MAT files, allow disk space for a temporary copy and enough RAM to load the full experiment.
   * New experiments record [metadata](Reproducibility.md) in `MTOData.Meta` by default. Leave **Rand Seed** checked to record each repetition's seed. To disable metadata recording in the GUI, run `setpref('MToP','SaveMeta',false)` in MATLAB. This setting persists until you change it to `true`.
   * Click **Load Data** to read saved data.
   * Open, save, export and reference selection share the last confirmed directory. Cancel leaves it unchanged. MToP starts in `MTO` when no previous directory is available. MToP hides its window while the standard MATLAB file dialog is open and restores it when you select a file or cancel.

### 3. Data Process Module

<img src="./ReadmeFigure/DataProcess-GUI.png" width="760px" alt="CMT results split by algorithm and merged again">

The example splits CMT into MFEA and MFDE results. Select both and click **Algorithm** under **Merge by** to recombine them. The tree keeps the original and both intermediate datasets. The [earlier workflow diagram](./ReadmeFigure/DataProcess.png) shows the previous layout.

1. **Load Data** opens one or more MAT files. Each root shows counts of problems (P), algorithms (A), repetitions (Reps) and checkpoints (CP). Expand it for names, decision coverage and stored metrics. Selecting any detail row selects its dataset once. Right-click a dataset and choose **View Metadata** to check seeds, evaluation counts, processing history and replay readiness. For merged data, each source lists its problem, algorithm and repetition indices. Older files without metadata remain usable.
2. Use **Up / Down** to set the order. Choose Reps, Algorithm or Problem under **Split by** or **Merge by**. The new results are selected and marked with an asterisk until saved. Split mixed single- and multi-objective data by problem before viewing Pareto metrics.
3. **Adjust Precision** rounds objectives and constraint violations. Use `-4` for four decimal places. Small violations may round to zero. Unchanged runs keep their absolute scores. The status line reports scores that could not be retained. **Reduce** skips datasets already within the checkpoint limit.
4. Double-click a root to rename it for display. **Save Data** prompts for one file or a folder for multiple files. Batch saves number conflicting names automatically. **Remove** leaves files on disk intact.

Load existing and new `MTOData` files together. The GUI merges in tree order and aligns matching settings on the other axes. If only part of the experiment overlaps, the tree shows separate groups and their input numbers. All groups can be saved, split or combined again. For example, merging algorithms with 20 and 30 repetitions produces a joint group of 20 and a separate group of 10. Each group aligns complete, unique matching seed lists and subsets independently. Missing, repeated, unrelated or partially overlapping seed lists still merge in recorded order. Check pairing before a signed-rank test. Matching tasks may supply missing reference information. An HV point alone cannot enable IGD.

For unequal checkpoint counts, **Use shortest** (default) samples each group down to its shortest history. Splitting cannot recover discarded checkpoints. **Keep all** retains every run’s original history, like [`'PreserveHistory',true`](./Command-Line.md#combine-runs-across-versions). When only some runs saved decisions, splitting out those runs restores their decisions.

Absolute scores such as `HV_RefPoint` follow their measured runs. If only some files contain a metric, `Meta.PartialMetrics` keeps the available blocks until a split isolates a complete comparison. This also preserves any curves and Pareto populations available for only part of a table. Relative metrics such as pooled HV and rankings require a new calculation. Splitting or merging repetitions also recomputes the feasible rate from the applicable runs.

---

## Tips

* Multi-task / many-task problems can be handled via selected algorithms
* Parallel flag is only effective for independent repetitions
* Always save your data after Metric calculations
