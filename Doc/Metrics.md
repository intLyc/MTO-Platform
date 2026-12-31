# Metrics in MToP

[← README](../README.md) · [Algorithms](Algorithms.md) · [Problems](Problems.md)

**23 metrics · 2 categories**

`Run_Time` appears in both tables and also carries the `Many-objective` label. Each metric counts once in the total. `Reps` displays the repetition count and has no metric entry.

[Adding a metric](#adding-a-metric)

## Contents

| Category | Metrics |
| :-- | --: |
| [Single-objective metrics](#single-objective-metrics) | 10 |
| [Multiobjective metrics](#multiobjective-metrics) | 14 |

Task support and constraint labels describe the problem types each metric accepts. Direction indicates which score is better. Search the [catalog](Command-Line.md) by label with `mto_list` and check a metric's reference requirements with `mto_info`.

```matlab
mto_setup();
entries = mto_list('Metrics','Task','Multi-task','Objective','Multi-objective');
disp({entries.Name});
metric = mto_info('HV_RefPoint','Metrics');
disp(metric.ReferenceRequirement);  % 'point'
```

- **Absolute** scores use a fixed evaluation rule. [Split, Merge and Reduce](Command-Line.md#combine-runs-across-versions) preserve compatible measurements, including saved `HV_RefPoint` scores. Changing the repetitions requires a fresh `FR` summary.
- **Relative** scores depend on the comparison set. Recompute them after processing. Each `_MTS` metric standardizes its base score across algorithms and runs separately for each task and checkpoint, then averages the z-scores across tasks.

## Single-objective metrics

<table>
<thead>
<tr><th>Year ↓</th><th>Metric / source</th><th>Task support</th><th>Direction</th><th>Result / constraints</th><th>Description</th><th>Publication</th><th>BibTeX</th></tr>
</thead>
<tbody>
<tr>
<td>2022</td>
<td><a href="../MTO/Metrics/Single-objective/Obj_CMT.m" title="Competitive objective value"><code>Obj_CMT</code></a> (TEVC)</td>
<td>multitask / many-task</td>
<td>Minimize ↓</td>
<td>Across tasks · absolute<br>competitive</td>
<td>Minimum feasible task objective at each checkpoint. An all-infeasible checkpoint yields NaN.</td>
<td><a href="https://doi.org/10.1109/TEVC.2022.3141819" title="Evolutionary Competitive Multitasking Optimization">Link</a></td>
<td>
<details>
<summary>BibTeX</summary>

```bibtex
@article{Li2022CompetitiveMTO,
  title      = {Evolutionary Competitive Multitasking Optimization},
  author     = {Li, Genghui and Zhang, Qingfu and Wang, Zhenkun},
  journal    = {IEEE Transactions on Evolutionary Computation},
  year       = {2022},
  volume     = {26},
  number     = {2},
  pages      = {278-289},
  doi        = {10.1109/TEVC.2022.3141819},
}
```

</details>
</td>
</tr>
<tr>
<td>2017</td>
<td><a href="../MTO/Metrics/Single-objective/Obj_MTS.m" title="Objective multitask score"><code>Obj_MTS</code></a> (arXiv)</td>
<td>multitask / many-task</td>
<td>Minimize ↓</td>
<td>Across tasks · relative<br>unconstrained / constrained</td>
<td>Mean of the task z-scores for <code>Obj</code>.</td>
<td><a href="https://arxiv.org/abs/1706.03470" title="Evolutionary Multitasking for Single-objective Continuous Optimization: Benchmark Problems, Performance Metric, and Baseline Results">Link</a></td>
<td>
<details>
<summary>BibTeX</summary>

```bibtex
@article{Da2017CEC2017-MTSO,
  title      = {Evolutionary Multitasking for Single-objective Continuous Optimization: Benchmark Problems, Performance Metric, and Baseline Results},
  author     = {Da, Bingshui and Ong, Yew-Soon and Feng, Liang and Qin, A Kai and Gupta, Abhishek and Zhu, Zexuan and Ting, Chuan-Kang and Tang, Ke and Yao, Xin},
  journal    = {arXiv preprint arXiv:1706.03470},
  year       = {2017},
}
```

</details>
</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Single-objective/CV.m" title="Constraint violation"><code>CV</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Minimize ↓</td>
<td>Per task · absolute<br>constrained</td>
<td>Recorded constraint-violation value per task.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Single-objective/FR.m" title="Feasible rate"><code>FR</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Maximize ↑</td>
<td>Per task, across runs · absolute<br>constrained</td>
<td>Fraction of runs with final <code>CV ≤ 0</code> for each task.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Single-objective/Obj.m" title="Objective value"><code>Obj</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Minimize ↓</td>
<td>Per task · absolute<br>unconstrained / constrained</td>
<td>Recorded objective value. Checkpoints with <code>CV &gt; 0</code> yield NaN.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Single-objective/Obj_AV.m" title="Average objective value"><code>Obj_AV</code></a></td>
<td>multitask / many-task</td>
<td>Minimize ↓</td>
<td>Across tasks · absolute<br>unconstrained / constrained</td>
<td>Arithmetic mean of task objectives at each checkpoint. An infeasible task makes the mean NaN.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Single-objective/Obj_NBR.m" title="Number of best results"><code>Obj_NBR</code></a></td>
<td>multitask / many-task</td>
<td>Maximize ↑</td>
<td>Across tasks and runs · relative<br>unconstrained / constrained</td>
<td>Counts tasks with the lowest mean final objective over feasible runs. Each tied winner gets credit. Tasks with no feasible runs are skipped.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Single-objective/Obj_Neg.m" title="Negated objective value"><code>Obj_Neg</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Maximize ↑</td>
<td>Per task · absolute<br>unconstrained / constrained</td>
<td>Negates <code>Obj</code> for maximization reporting and preserves infeasible values as NaN.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Single-objective/Obj_UV.m" title="Unified objective value"><code>Obj_UV</code></a></td>
<td>multitask / many-task</td>
<td>Minimize ↓</td>
<td>Across tasks · relative<br>unconstrained / constrained</td>
<td>Mean of <code>Obj</code> across tasks after per-task min–max normalization over all algorithms, runs and checkpoints.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Run_Time.m" title="Runtime"><code>Run_Time</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Minimize ↓</td>
<td>Per problem · absolute<br>unconstrained / constrained / competitive</td>
<td>Recorded wall-clock runtime in seconds for each problem, algorithm and run.</td>
<td>—</td>
<td>—</td>
</tr>
</tbody>
</table>

[↑ Contents](#contents)

## Multiobjective metrics

Use `[~,info] = mto_reference(D)` to [check the references](References.md) in a problem or archive. Multiobjective quality metrics evaluate feasible nondominated solutions. Competitive metrics (`_CMT`) pool tasks within a problem and require comparable objectives in the same order and units.

- **Known front** (`front`). IGD, IGD+ (`IGDp`) and their derivatives require a known Pareto front for every task. A fixed HV point alone cannot establish a front.
- **Fixed point** (`point`). `HV_RefPoint` requires one usable `HVPoint` per task. A front and a point can be supplied independently.
- **Pooled results** (`pooled`). `HV`, `HV_MTS`, `HV_CMT`, `Spread` and `Spread_CMT` derive bounds or extremes from final feasible solutions pooled across algorithms and runs.

The [HV implementation](../MTO/Metrics/Multi-objective/Utils/getHV.m) computes exact volumes for up to four objectives and uses Monte Carlo sampling for five or more.

<table>
<thead>
<tr><th>Year ↓</th><th>Metric / source</th><th>Task support</th><th>Direction</th><th>Result / constraints</th><th>Description</th><th>Publication</th><th>BibTeX</th></tr>
</thead>
<tbody>
<tr>
<td>2022</td>
<td><a href="../MTO/Metrics/Multi-objective/HV_CMT.m" title="Competitive hypervolume"><code>HV_CMT</code></a> (TEVC)</td>
<td>multitask / many-task</td>
<td>Maximize ↑</td>
<td>Pooled task front · relative<br>competitive</td>
<td>Normalized hypervolume of the joint task front using bounds from the pooled final front.</td>
<td><a href="https://doi.org/10.1109/TEVC.2022.3141819" title="Evolutionary Competitive Multitasking Optimization">Link</a></td>
<td>
<details>
<summary>BibTeX</summary>

```bibtex
@article{Li2022CompetitiveMTO,
  title      = {Evolutionary Competitive Multitasking Optimization},
  author     = {Li, Genghui and Zhang, Qingfu and Wang, Zhenkun},
  journal    = {IEEE Transactions on Evolutionary Computation},
  year       = {2022},
  volume     = {26},
  number     = {2},
  pages      = {278-289},
  doi        = {10.1109/TEVC.2022.3141819},
}
```

</details>
</td>
</tr>
<tr>
<td>2022</td>
<td><a href="../MTO/Metrics/Multi-objective/IGD_CMT.m" title="Competitive inverted generational distance"><code>IGD_CMT</code></a> (TEVC)</td>
<td>multitask / many-task</td>
<td>Minimize ↓</td>
<td>Pooled task front · absolute<br>competitive</td>
<td>IGD of the joint task front against the nondominated union of the known task fronts.</td>
<td><a href="https://doi.org/10.1109/TEVC.2022.3141819" title="Evolutionary Competitive Multitasking Optimization">Link</a></td>
<td>
<details>
<summary>BibTeX</summary>

```bibtex
@article{Li2022CompetitiveMTO,
  title      = {Evolutionary Competitive Multitasking Optimization},
  author     = {Li, Genghui and Zhang, Qingfu and Wang, Zhenkun},
  journal    = {IEEE Transactions on Evolutionary Computation},
  year       = {2022},
  volume     = {26},
  number     = {2},
  pages      = {278-289},
  doi        = {10.1109/TEVC.2022.3141819},
}
```

</details>
</td>
</tr>
<tr>
<td>2022</td>
<td><a href="../MTO/Metrics/Multi-objective/IGDp_CMT.m" title="Competitive inverted generational distance plus"><code>IGDp_CMT</code></a> (TEVC)</td>
<td>multitask / many-task</td>
<td>Minimize ↓</td>
<td>Pooled task front · absolute<br>competitive</td>
<td>IGD+ of the joint task front against the nondominated union of the known task fronts.</td>
<td><a href="https://doi.org/10.1109/TEVC.2022.3141819" title="Evolutionary Competitive Multitasking Optimization">Link</a></td>
<td>
<details>
<summary>BibTeX</summary>

```bibtex
@article{Li2022CompetitiveMTO,
  title      = {Evolutionary Competitive Multitasking Optimization},
  author     = {Li, Genghui and Zhang, Qingfu and Wang, Zhenkun},
  journal    = {IEEE Transactions on Evolutionary Computation},
  year       = {2022},
  volume     = {26},
  number     = {2},
  pages      = {278-289},
  doi        = {10.1109/TEVC.2022.3141819},
}
```

</details>
</td>
</tr>
<tr>
<td>2017</td>
<td><a href="../MTO/Metrics/Multi-objective/HV_MTS.m" title="Hypervolume multitask score"><code>HV_MTS</code></a> (arXiv)</td>
<td>multitask / many-task</td>
<td>Maximize ↑</td>
<td>Across tasks · relative<br>unconstrained / constrained</td>
<td>Mean of the task z-scores for normalized <code>HV</code>.</td>
<td><a href="https://arxiv.org/abs/1706.03470" title="Evolutionary Multitasking for Single-objective Continuous Optimization: Benchmark Problems, Performance Metric, and Baseline Results">Link</a></td>
<td>
<details>
<summary>BibTeX</summary>

```bibtex
@article{Da2017CEC2017-MTSO,
  title      = {Evolutionary Multitasking for Single-objective Continuous Optimization: Benchmark Problems, Performance Metric, and Baseline Results},
  author     = {Da, Bingshui and Ong, Yew-Soon and Feng, Liang and Qin, A Kai and Gupta, Abhishek and Zhu, Zexuan and Ting, Chuan-Kang and Tang, Ke and Yao, Xin},
  journal    = {arXiv preprint arXiv:1706.03470},
  year       = {2017},
}
```

</details>
</td>
</tr>
<tr>
<td>2017</td>
<td><a href="../MTO/Metrics/Multi-objective/IGD_MTS.m" title="Inverted generational distance multitask score"><code>IGD_MTS</code></a> (arXiv)</td>
<td>multitask / many-task</td>
<td>Minimize ↓</td>
<td>Across tasks · relative<br>unconstrained / constrained</td>
<td>Mean of the task z-scores for <code>IGD</code>.</td>
<td><a href="https://arxiv.org/abs/1706.03470" title="Evolutionary Multitasking for Single-objective Continuous Optimization: Benchmark Problems, Performance Metric, and Baseline Results">Link</a></td>
<td>
<details>
<summary>BibTeX</summary>

```bibtex
@article{Da2017CEC2017-MTSO,
  title      = {Evolutionary Multitasking for Single-objective Continuous Optimization: Benchmark Problems, Performance Metric, and Baseline Results},
  author     = {Da, Bingshui and Ong, Yew-Soon and Feng, Liang and Qin, A Kai and Gupta, Abhishek and Zhu, Zexuan and Ting, Chuan-Kang and Tang, Ke and Yao, Xin},
  journal    = {arXiv preprint arXiv:1706.03470},
  year       = {2017},
}
```

</details>
</td>
</tr>
<tr>
<td>2017</td>
<td><a href="../MTO/Metrics/Multi-objective/IGDp_MTS.m" title="Inverted generational distance plus multitask score"><code>IGDp_MTS</code></a> (arXiv)</td>
<td>multitask / many-task</td>
<td>Minimize ↓</td>
<td>Across tasks · relative<br>unconstrained / constrained</td>
<td>Mean of the task z-scores for <code>IGDp</code>.</td>
<td><a href="https://arxiv.org/abs/1706.03470" title="Evolutionary Multitasking for Single-objective Continuous Optimization: Benchmark Problems, Performance Metric, and Baseline Results">Link</a></td>
<td>
<details>
<summary>BibTeX</summary>

```bibtex
@article{Da2017CEC2017-MTSO,
  title      = {Evolutionary Multitasking for Single-objective Continuous Optimization: Benchmark Problems, Performance Metric, and Baseline Results},
  author     = {Da, Bingshui and Ong, Yew-Soon and Feng, Liang and Qin, A Kai and Gupta, Abhishek and Zhu, Zexuan and Ting, Chuan-Kang and Tang, Ke and Yao, Xin},
  journal    = {arXiv preprint arXiv:1706.03470},
  year       = {2017},
}
```

</details>
</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Multi-objective/HV.m" title="Hypervolume"><code>HV</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Maximize ↑</td>
<td>Per task · relative<br>unconstrained / constrained</td>
<td>Hypervolume after normalization by the pooled final front’s objective ranges with a 10% margin.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Multi-objective/HV_RefPoint.m" title="Reference-point hypervolume"><code>HV_RefPoint</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Maximize ↑</td>
<td>Per task · absolute<br>unconstrained / constrained</td>
<td>Hypervolume in original objective units measured against the task’s fixed point. Use the same point for all algorithms and runs.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Multi-objective/IGD.m" title="Inverted generational distance"><code>IGD</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Minimize ↓</td>
<td>Per task · absolute<br>unconstrained / constrained</td>
<td>Mean nearest Euclidean distance from the task reference front to its feasible nondominated front.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Multi-objective/IGD_AV.m" title="Average inverted generational distance"><code>IGD_AV</code></a></td>
<td>multitask / many-task</td>
<td>Minimize ↓</td>
<td>Across tasks · absolute<br>unconstrained / constrained</td>
<td>Arithmetic mean of <code>IGD</code> across tasks at each checkpoint.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Multi-objective/IGDp.m" title="Inverted generational distance plus"><code>IGDp</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Minimize ↓</td>
<td>Per task · absolute<br>unconstrained / constrained</td>
<td>IGD+ averages the nearest distance from each reference solution, counting only objective values worse than the reference.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Run_Time.m" title="Runtime"><code>Run_Time</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Minimize ↓</td>
<td>Per problem · absolute<br>unconstrained / constrained / competitive</td>
<td>Recorded wall-clock runtime in seconds for each problem, algorithm and run.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Multi-objective/Spread.m" title="Generalized spread"><code>Spread</code></a></td>
<td>Single-task / multitask / many-task</td>
<td>Minimize ↓</td>
<td>Per task · relative<br>unconstrained / constrained</td>
<td>Generalized spread using reference extremes from final feasible nondominated fronts pooled across algorithms and runs.</td>
<td>—</td>
<td>—</td>
</tr>
<tr>
<td>—</td>
<td><a href="../MTO/Metrics/Multi-objective/Spread_CMT.m" title="Competitive generalized spread"><code>Spread_CMT</code></a></td>
<td>multitask / many-task</td>
<td>Minimize ↓</td>
<td>Pooled task front · relative<br>competitive</td>
<td>Generalized spread of the joint task front using the extremes of the pooled final front.</td>
<td>—</td>
<td>—</td>
</tr>
</tbody>
</table>

[↑ Contents](#contents)

## Adding a metric

Keep the function name and the second-line catalog tags. For a standard per-run metric these are enough. Report `IsRelative` on the result so data processing can distinguish absolute measurements from scores that depend on the comparison group.

When the calculation requires more information, put one optional JSON object on the third line. For example, [IGD_AV](../MTO/Metrics/Multi-objective/IGD_AV.m) takes the mean of per-task IGD values.

```matlab
function result = IGD_AV(MTOData, varargin)
% <Multi-task/Many-task> <Multi-objective> <None/Constrained>
% MToP {"Base":"IGD","Aggregate":"taskMean"}
```

| Field | Meaning |
| --- | --- |
| `Reference` | Use `front` for a known Pareto front, `point` for a fixed HV point, or `pooled` for a comparison built from final fronts. Omit for ordinary scalar metrics. |
| `Competitive` | Set to `true` when one front combines the tasks of a problem. Pass the same flag to `ComputeParetoMetric`. The tasks must have equal objective counts and, for a fixed point, the same point. |
| `Base` | Name of a metric read through `ReadMetricResult`. Derived metrics inherit its reference and calculator settings. |
| `Aggregate` | Use `repetitions` to recompute a summary when the run set changes. Use `taskMean` for an arithmetic task average of a base metric. |
| `Input` | The default is `Results`. Use `RunTimes` for a timing measure that survives objective rounding. |
| `History` | Set to `true` when a scalar metric can recover a missing convergence curve from the archived history. |
| `Calculator`, `Normalization`, `SampleFrom` | Optional source names for checksums and the first objective count that uses random sampling. |

Use `[spec,dependencies] = MetricDefinition(name)` to inspect the declaration and the chain of bases in evaluation order. The [reader](../MTO/Metrics/Utils/MetricDefinition.m) reads installed source headers without running metric code.
