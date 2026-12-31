# Choosing multi-objective references

[MATLAB API](Command-Line.md) · [Agent requests](Agent.md) · [Custom problems](Migration-1x.md) · [Reproducibility](Reproducibility.md)

A reference front describes the target solutions for a distance metric. A fixed hypervolume point bounds a box in the original minimization coordinates. A problem can supply either, both, or neither. These settings control evaluation after the solver runs. They do not change decomposition weights, selection, the evaluation budget or the stored populations.

## Check a problem or archive

```matlab
mto_setup();
[refs, info] = mto_reference('MOSCP2');
disp(info.DefaultMetric);
disp(info.Reason);
disp(struct2table(info.Tasks));
```

The first input also accepts a live `Problem`, an `MTOData` structure or a trusted MAT filename. Use an object to inspect nondefault parameters. The first output contains the full task settings. The compact second output omits front matrices and includes per-task eligibility, point coordinates, lower bounds when available and the source of each reference. `Groups` reports whether tasks within each problem have the same objective count and a front can be pooled. Check objective order, units and interpretation before pooling.

| Metric | Required input | Scope |
| --- | --- | --- |
| `IGD`, `IGDp`, `IGD_AV`, `IGD_MTS`, `IGDp_MTS` | Known reference front for every task | Per-task distances followed by the requested aggregation |
| `IGD_CMT`, `IGDp_CMT` | Known fronts and a comparable objective space within each problem | Nondominated union of task fronts |
| `HV_RefPoint` | One usable fixed point per task | Original objective units |
| `HV`, `HV_MTS`, `Spread` | Recorded populations | Reference derived from the comparison set |
| `HV_CMT`, `Spread_CMT` | Recorded populations with comparable objectives | Tasks pooled within each problem |

Test and automatic reports select one metric across the multi-objective group. Automatic reports put single-objective problems in a separate table when both groups are present. Multi-objective priority is `IGD`, then `HV_RefPoint`, then `HV`. Single-objective runs keep `Obj`. An explicit request never changes metrics or silently drops tasks. Check `info.Reason` for the automatic choice. `MToP:MissingReference` signals insufficient evidence, `MToP:InvalidReference` an invalid configuration or impossible fixed box, and `MToP:IncompatibleMetric` incompatible objective dimensions for pooling. A run with no feasible solutions keeps the existing numerical conventions for its metric.

## Specify a fixed point

```matlab
p = mto_problem('MOSCP2','N',12,'maxFE',144);
D = mto_run('NSGA_II',p,'Reps',2,'GlobalSeed',2333);
[R, D] = mto_metric(D,'HV_RefPoint');
spec = struct('HVPoint',[110 70],'Source','Alternative for all four tasks');
[alternative, unchanged, hit] = mto_metric(D,'HV_RefPoint','Reference',spec);
assert(~hit && isequaln(D,unchanged));
```

The first score uses the task defaults. The example override changes T1 and T2 as well. Keep the same point, objective definition and units across algorithms and batches. For five or more objectives, HV uses Monte Carlo sampling. Match the random stream and execution mode too. Pooled `HV` normalizes against all participating algorithms and repetitions. Changing the comparison set can change that score even if a population stays identical.

For saved results, `FinalFeasible` counts feasible rows at the final checkpoint across algorithms and repetitions. `InsideHVPoint` counts those strictly better than the point in every objective. A zero count can reflect a poor run. MToP reports coverage and preserves a legitimate zero. A proven lower bound that rules out any positive volume disables that fixed point. Observed scores never determine the point.

## Sensor coverage problems

New MOSCP2 experiments use `[80 40]` for T1 and T2, and `[110 70]` for T3 and T4. The last two tasks have 31 and 34 sensors. Their costs are at least 41 and 44, so the historical cost coordinate 40 cannot give positive HV. The standard MOSCP tasks keep their original point. Neither problem supplies a known front.

For a saved experiment, review the proposed changes and apply them to all algorithms in the same analysis. The following example assumes a standard MOSCP2 archive with saved populations.

```matlab
D = mto_load('experiment.mat');
[~, info] = mto_reference(D);
if isfield(info,'SuggestedReference')
    spec = info.SuggestedReference;
    disp(struct2table(spec));
    R = mto_metric(D,'HV_RefPoint','Reference',spec);
    report = mto_report(D,'Metrics','HV_RefPoint','Reference',spec, ...
        'OutputDir',tempname);
end
```

Loading an archive preserves its recorded points and scores. If the archived task definition cannot be verified, check the sensor counts yourself. For the standard four tasks named `MOSCP2`, [MOSCP2-Reference.json](Examples/MOSCP2-Reference.json) changes only T3 and T4. Load it through **Load reference...** or pass the filename as `Reference`. A mixed [merge by algorithm or repetition](Command-Line.md#combine-runs-across-versions) of both recognized defaults uses the corrected points for fresh comparisons. Splitting the sources apart restores the original points and saved scores.

<details>
<summary>How the sensor counts determine the defaults</summary>

For n sensors the historical point is retained for 5–36 sensors in MOSCP and 5–29 in MOSCP2. Outside these ranges the point is `[110, max(70, floor(1.625*n + b) + 1)]`, with b = 0 for MOSCP and b = 10 for MOSCP2. Coverage loss is at most 100. At radius 0.25 each sensor costs at most 1.625 including its unit cost. The extra uncovered-area charge is at most b.

On the bundled 50 × 50 grid a sensor of radius r in [0.1, 0.25] covers at most 124 points and at most a fraction r². Thus the covered fraction q satisfies q ≤ min(1, 124n/2500, Σr²). Four sensors cannot reduce coverage loss below 80. The cost is at least 1.1n for both problems. MOSCP2 also satisfies n + 10Σr² + 10(1−q) ≥ n + 10.

To verify the grid bounds, extend the grid to an infinite lattice and ignore the positive distance offset. In grid units, translation and reflection place any center in [0, 1/2]². Divide this square into nine cells of side 1/6. For each cell, sort the distances from lattice points in {−7,…,8}² to the closest point of the cell. Multiply by 0.0408, a lower bound on the grid spacing. All other points are out of range. At most 124 distances per cell are ≤ 0.25. For each such distance d at position k starting at 1, k / (2500 max(0.1,d)²) is below 0.905. The kth covered point requires radius at least max(0.1,d), giving the claimed fraction bound.

</details>

## Configure individual tasks

A single `HVPoint` can apply to all tasks of one problem with matching objective counts. For multiple problems or different points, specify one-based `Problem` and `Task` indices. `Name` optionally checks the exact displayed name. Omitted tasks retain their archived settings. Recheck indices after splitting or merging datasets. A full ordered list with one entry per task is also accepted.

For a single historical MOSCP2 problem at index 1, the following UTF-8 JSON file replaces the last two points. Supply it with `'Reference','points.json'` to `mto_reference`, `mto_metric`, `mto_preview` or `mto_report`. For preflight, set `config.Reference` before calling `mto_validate`.

```json
[
  {"Problem": 1, "Task": 3, "HVPoint": [110, 70], "Source": "Example protocol"},
  {"Problem": 1, "Task": 4, "HVPoint": [110, 70], "Source": "Example protocol"}
]
```

In **Experiment**, open the performance metric menu. **Set HV point...** accepts one JSON array for a single problem with equal task dimensions. **Load reference...** reads task settings from JSON. **Clear reference** or loading a new dataset restores the archived interpretation. Hover over the menu for diagnostics. The Test population view works without IGD and uses crosses for fixed points when a front is absent.

## Declare a front

`Front` is a finite real K-by-M matrix. Supplying a multi-row `Front` declares a known reference set unless `FrontKind` says otherwise. Use `'known'` explicitly for a certified one-row front. A measured approximation belongs to `'empirical'`. Neither empirical nor `'unknown'` nor `'none'` enables standard IGD. The platform can check shape and provenance declarations. The reference provider is responsible for scientific validity.

```matlab
x = linspace(0,1,101)';
ref = struct('Front',[x,1-x],'FrontKind','known', ...
    'HVPoint',[1.1 1.1],'Source','Analytic line, 101 samples');
P = mto_problem(@(X)[X(:,1),1-X(:,1)],0,1,'M',2, ...
    'Reference',ref,'N',16,'maxFE',96);
[D, plan] = mto_run('NSGA_II',P);
scores = mto_metric(D,{'IGD','HV_RefPoint'});
```

Pass `P` itself as the override for the same single problem. Set `P.setReference(spec)` to replace the live configuration and `P.setReference([])` to clear it. For a task array, specify each task's `Reference` or one problem-level configuration. Keep the exact settings alongside a study. `Report.mat` includes a separate `Reference` variable for explicit overrides. `Summary.json` contains a compact description.

## Existing data

Open the MAT file in **Experiment** and choose **HV-RefPoint** directly when the saved points are valid. The GUI and command line use the same resolver. A missing `Fnc` or an unavailable problem implementation does not prevent reuse of a recorded point. **Load reference...** supplies a different analysis protocol or missing evidence. **Clear reference** returns to the file's settings.

When combining algorithms or repetitions, a matched task can supply a missing reference point or certify an identical saved front whose provider was omitted. MToP keeps the source descriptors for later splits. Conflicting explicit settings stay in separate groups, with the documented exception for the two sensor defaults.

```matlab
D = mto_load('experiment.mat');
[refs, info] = mto_reference(D);
if info.CanHVRefPoint
    [score, D, hit] = mto_metric(D,'HV_RefPoint');
    disp(hit);
    disp(score.TableData);
end
```

- The 1.x `Problems.Optimum` cell remains numeric per task. A finite row with the correct objective count can supply a fixed point. It cannot certify a Pareto front. Historical OPF placeholders and points that violate proven lower bounds require a valid replacement for scoring.
- A verified reference front can also supply its column maxima for fixed HV. Before merging on any axis, MToP checks complete and partial `HV_RefPoint` caches for missing points. The task labels and dimensions must match and the available coordinates must agree. Conflicting fixed points stay separate when matching problems. It never infers a reference from a score alone.
- GUI experiments and command-line runs can add `Problems(p).ReferenceOverride` for task settings that `Optimum` alone cannot express. This preserves certified singleton fronts and independent HV points after saving, loading or splitting. An explicitly omitted point stays absent. Keep `plan.Reference` to document the full protocol or apply it to another dataset.

[Processing](Command-Line.md#combine-runs-across-versions) preserves absolute measurements independently of whether the current installation can compute the metric. Scoring still checks eligibility. An old IGD result calculated against a lone point stays in the file but cannot serve as a valid IGD comparison. Supplying a new analysis reference bypasses the stored scores without overwriting them.

When an earlier export has already discarded scores, merge its source files again to preserve the recorded numbers. If only the raw objectives and reference points remain, MToP can compute fresh HV. Current four-objective HV is exact. Earlier Monte Carlo estimates can differ even with identical points and populations.
