# Running MToP with an LLM agent

The agent interface runs MATLAB locally. Python, command-line tools and other clients can generate UTF-8 JSON and launch a batch job. A MATLAB client can pass a scalar structure and receive the same response as a structure.

## First run

Copy [Benchmark.json](Examples/Benchmark.json) and [Analysis.json](Examples/Analysis.json) to a working directory outside the repository. From that directory, replace the platform path in the commands below. Use a new output directory for each run.

```sh
matlab -batch "addpath('/path/to/MTO/CommandLine'); mto_agent()"
matlab -batch "addpath('/path/to/MTO/CommandLine'); mto_agent('Benchmark.json')"
matlab -batch "addpath('/path/to/MTO/CommandLine'); mto_agent('Analysis.json')"
```

The example runs MFEA and MFDE on CMT1 for three repetitions with a small budget, then computes two metrics and exports tables and convergence plots. Its budget is intended for a workflow check.

Relative filenames resolve from the JSON file's directory. For a MATLAB structure they resolve from the caller's working directory. Actions that create files reserve a new `OutputDir` (default `Results`). Existing directories are protected, including after a failed job.

## Discover, check and execute

```matlab
api = mto_agent();
disp(api.Result.Actions);
disp(api.Result.RunOptionAliases);
list = mto_agent(struct('Action','list','Kind','Algorithms','Constrained',true));
entry = mto_agent(struct('Action','info','Name','MFEA','Kind','Algorithms'));
disp(entry.Result.Parameters);
disp(entry.Result.ParameterSchema);

cfg = jsondecode(fileread('Benchmark.json'));
cfg.Action = 'validate';
pre = mto_agent(cfg);
assert(pre.Ok);
disp(pre.Result);
% Check the budget and warnings before a formal run.
cfg.Action = 'run';
reply = mto_agent(cfg);
assert(reply.Ok);
check = mto_agent(struct('Action','replay','Input',reply.Result.DataFile));
assert(check.Ok && check.Result.Matched);
```

`RunOptionAliases` maps older option names to their [recommended spellings](Command-Line.md#run-options). `Defaults` keeps the existing keys. Use one spelling per setting. The JSON `run` and `validate` actions accept `Parallel`, `ResultsNum`, `SaveDec` and `GlobalSeed`. A run writes `MTOData.mat` with metadata under `OutputDir`. For `solve`, use `ResultsNum` and `GlobalSeed`. In `metric` and `report`, `Parallel` controls metric evaluation and `GlobalSeed` controls the analysis seed.

Each action has a `Required` and `Optional` field list in `api.Result.Actions`. Field names are case-sensitive. An algorithm or problem can be a catalog name or an object with `Name`, optional `DisplayName` and overrides in `Parameters`. Read `Result.ParameterSchema` from `info` and pass either a `Key` or one of its `Aliases`. The existing `Result.Parameters` list keeps its original fields. Most parameters are numeric scalars. For declared text choices use the exact `Options` tokens, such as `"Operator":"DE/GA"` for AEMEA, `"Operator":"NS/SP"` for MO-EMEA or `"SourceScope":"active"` for AMES-RET. CMO-LKT accepts `"Parameters":{"F":[0.6,0.8,1],"CR":[0.1,0.2,1]}` and requires `N` divisible by five and at least 20. Problem entries also accept `N` and `maxFE`. Entries with different fields can be placed in the same JSON array. For settings requiring MATLAB expressions or complex data structures, pass a configured object to [mto_run](Applications.md).

| Action | Input and behavior |
| --- | --- |
| `describe` | Return actions, defaults and a validation example. Also the default with no input. |
| `list` | Set `Kind` to Algorithms, Problems or Metrics. [Catalog filters](Command-Line.md#discover-available-classes) are optional. |
| `info` | Set `Name` and optionally `Kind`. Constructing a problem may load additional software or data. |
| `reference` | Set `Input` to a catalog problem name or a trusted MAT file. Inspect `Result.Tasks`, `Groups`, `DefaultMetric` and `Reason`. Optional `Reference` accepts an object, array or JSON path. |
| `doctor` | Check MATLAB, toolboxes, duplicate names and [native benchmark dependencies](Command-Line.md#native-benchmarks) in `Result.Mex`. |
| `validate` | Use the run fields and optionally `Metrics` to check planned analyses. Check names, numeric settings, task and objective types, budget, estimated dense result bytes and output location without executing an optimizer or writing experiment results. |
| `run` | Set Algorithms and Problems. Supports Reps, ResultsNum, GlobalSeed, Parallel and SaveDec. Writes MTOData.mat with metadata. |
| `solve` | Set Algorithm and the name of an [application registered in MATLAB](Applications.md#register-an-application-for-json). Returns X, F, feasibility and actual FE. Multi-objective runs include `Result.Reference` and `Result.ReferenceFile`. The saved MTOData.mat can be analyzed directly. |
| `inspect` | Input is a trusted MAT file. Return the layout, decision coverage, known seeds and replay requirements. Each rectangular source includes a `Selection` with the Problems, Algorithms and Reps fields for replay. |
| `process` | Supply Input, Operation and Argument. Input accepts a file or list of files. Split and Merge accept Problems, Algorithms or Reps. Set `PreserveHistory` to true on Merge to retain unequal histories. Reduce takes a count. Precision takes an exponent. Writes one or more MAT files. |
| `metric` | Supply Input and Metrics. Returns numeric tables and writes a MAT file. UseCache=false leaves saved caches unchanged. |
| `report` | Supply Input and optional [report settings](Command-Line.md#compute-metrics-and-build-a-table). Read Summary.json and Report.mat, including Skipped. |
| `replay` | Supply Input and optionally Problems, Algorithms, Reps or an absolute Tolerance. Select one source at a time. See [replay](Reproducibility.md). |

`list` reads catalog labels. Both `info` and `validate` can construct a problem, which may initialize an external runtime or generate local benchmark data. For example, [PKACP](Reproducibility.md#record-new-experiments) creates its task cache on first use.

For successive `process` jobs, pass the entire `Result.Files` array as the next `Input` and choose a fresh `OutputDir`. A [partial merge](Command-Line.md#combine-runs-across-versions) can return multiple files. Each `Result.Changes.Groups` entry identifies the contributing input positions, selections and output shape. Read every returned file to include unmatched runs.

Catalog labels are preliminary suitability checks. They cannot guarantee every solver's population restrictions, third-party environment or external model behavior. Storage estimates cover dense double result arrays at the requested size. They exclude captured inputs, metadata, caches and MAT compression. Actual FE can cross the budget at the end of an iteration.

For historical inputs, `inspect` lists complete metrics and any `PartialMetrics` saved for a subset. A subsequent split can restore them. Recalculate relative metrics on the new comparison set. See [cross-version processing](Command-Line.md#combine-runs-across-versions).

## Select a multi-objective metric

Check `{"Action":"reference","Input":"MOSCP2"}` before planning the analysis. `info` and `inspect` also include a reference summary for multi-objective problems. Metric entries expose `ReferenceRequirement`. IGD requires known fronts for every task.

New MOSCP2 runs default to `HV_RefPoint`. For a historical MAT file, use its path as `Input`. If the archived point is provably unusable, automatic analysis falls back to pooled `HV`. When `reference` returns `Result.SuggestedReference`, pass that array as `Reference` with `"Metrics":["HV_RefPoint"]` to [rescore the saved populations](References.md#sensor-coverage-problems). Recheck the task indices after a merge or split.

Use the same [reference settings](References.md) in `validate`, `metric` and `report`. Keep these analysis fields out of `run`. A JSON filename is relative to the request file. For a fixed-point comparison with a point chosen in advance, an example request is

```json
{
  "Action": "report",
  "Input": "experiment/MTOData.mat",
  "Metrics": ["HV_RefPoint"],
  "Reference": {"HVPoint": [110, 70], "Source": "Example protocol"},
  "OutputDir": "fixed-hv"
}
```

Automatic mixed-objective reports list the original problem indices for each metric in `Result.ProblemIndices`. Single-objective problems use `Obj`. Multi-objective problems share one applicable metric.

Read `Result.Reference.Tasks` for feasibility and point coverage. With an override, `metric` returns the requested scores, preserves the original caches in its MAT copy and saves the full settings separately at `Result.ReferenceFile`. The `report` action stores those settings in Report.mat. Resolve `MToP:MissingReference` or `MToP:InvalidReference` before retrying. An explicit metric never falls back to another score.

## Completion and errors

The response includes `Ok`, `Version`, `Action`, `Result`, `Warnings`, `Error` and `ManifestFile`. A MATLAB caller receiving an output should check `Ok`. With no output argument, MATLAB prints a JSON response and raises an error on a failed action so batch jobs exit unsuccessfully. Check `Warnings` even when `Ok` is true. Repeated solver diagnostics such as `MToP:EmptyLearningPeriod` appear once. For external callbacks only the last visible MATLAB warning may be promoted. Consult `Manifest.json` and its captured `Log` for other output. MATLAB startup messages can appear separately.

After reserving a new output folder, an action writes `Manifest.json` with the request, release, response and any captured log. Validation, discovery, inspection and replay do not write one. A failure can leave partial files. Read the failure identifier and message before retrying in a new directory. A replay mismatch is a completed comparison with `Matched=false`. JSON encodes nonfinite numeric values as null. Use the MAT output for exact values.

For metric and report jobs, `GlobalSeed` controls the client random stream (default 2333). The response records this setting as `Result.AnalysisSeed`. Parallel Monte Carlo also uses worker streams. A cache hit shows the saved value. Explicitly request `ForceRecompute` for a fresh calculation. Only load trusted files and register trusted application code.
