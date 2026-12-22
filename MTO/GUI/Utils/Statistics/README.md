# Statistics: original table presentation

The GUI delegates to `UpdateExperimentStatistics`. Edit numerical methods in
`ComputeFriedmanHolm`, `ComputeWilcoxonTest`, and `HolmAdjust`. The mlapp and .m
entry points already call the external helper; these helper edits take effect
without modifying the component layout or repacking mlapp.

## Table (preserved original format)

- Friedman: `Ranking` (two decimal places), `p-value` (four decimal places,
  `*` for significance), and `Base` in the reference column. No annotations
  or parenthesized text added to table labels. Small p values may display
  `0.0000` due to the original four-decimal format, not an exact zero.
- Wilcoxon: append only `+`, `-`, `=` to performance cells. The summary is
  `+ / - / =`, with three counts and `Base` for the reference algorithm.
- Undefined comparisons are blank, never reported as equality.
- Overall Friedman p is printed to the command window, not the table.
  Baseline and display-format changes do not repeat that output.

## Calculation

- Display Mean/Mean&Std/Std uses omitnan: statistics of successful runs.
  An entirely failed cell remains NaN. Median also uses omitnan.
- Friedman mean calculates mean(raw,3,'omitnan') independently of the selected
  display statistic. All-failed cells rank worst. Partial failure does not
  penalize this conditional-mean comparison, which is not a success-rate test.
- Friedman all reps retains the original row definition: each problem/run
  compares all k algorithms, then averages ranks across those rows. Ranking
  lies in [1,k] and uses the same rows as the Friedman test with reps=1.
  These rows are assumed independent for inference; repeated runs or related
  stream tasks are not automatically independent benchmark problems.
- NaN means no feasible solution. For per-run comparisons, orient objectives
  to minimization first, then replace NaN with +Inf. Failures tie for worst.
  All-failed rows remain tied. All-tied datasets produce p=1.
- Friedman p-value cells contain Holm-adjusted post-hoc comparisons against
  the baseline. Raw p values use MATLAB's tied-rank variance stats.sigma.
  Stars require both overall p<0.05 and adjusted p<0.05.
- Wilcoxon Rank-sum and Wilcoxon Signed-rank are unadjusted by default.
  The two `(Holm)` options correct all comparisons against the selected
  base algorithm separately for each row. Symbols and totals use the
  adjusted p values. Signed-rank pairs runs by repetition index, so verify
  that the order matches the experimental design.
  Both tests use the individual repetitions for significance. Signed-rank
  treats equal failures as a zero difference and one-sided failures as tied
  at the largest absolute rank. Rank-sum handles ties in the pooled sample.
  Values within the sum of their floating-point spacings are treated as tied.
- For a significant comparison (p < 0.05), `+` means the displayed statistic
  is better than Base and `-` means it is worse, using the metric's Min/Max
  direction. Mean&Std compares means. Other views compare their selected
  statistic. NaN ranks worst. Non-significant comparisons and numerical ties
  show `=`. Changing views can change the symbols and counts while preserving
  the p values. The test does not establish a difference in means or standard
  deviations specifically.
- The GUI passes `app.ETableData` before string formatting. Standalone calls
  default to the mean with NaNs omitted unless the final `tableData` argument
  supplies another statistic (one value per row and algorithm).
  `ComputeWilcoxonHolm` returns both `RawP` and `AdjustedP`. For unadjusted
  tests these fields are identical.
