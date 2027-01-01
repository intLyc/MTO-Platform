# Multitask Optimization Platform (MToP)

> [!TIP]
> We also provide **[pyemt](https://github.com/intLyc/pyemt)**, a pure Python version of MToP. See the [supported algorithms and benchmarks](https://github.com/intLyc/pyemt/blob/main/docs/implementations.md).

[![](https://img.shields.io/badge/Download-Latest-green)](https://github.com/intLyc/MTO-Platform/archive/refs/heads/master.zip)
[![](https://img.shields.io/badge/Release-v2.0-orange)](#release-highlights-of-mtop-v20)
[![](https://img.shields.io/badge/Matlab-%3E%3DR2022b-blue)](#mto-platform)

[![GitHub Repo stars](https://img.shields.io/github/stars/intLyc/MTO-Platform?style=social)](#mto-platform)
[![GitHub forks](https://img.shields.io/github/forks/intLyc/MTO-Platform?style=social)](#mto-platform)
[![GitHub watchers](https://img.shields.io/github/watchers/intLyc/MTO-Platform?style=social)](#mto-platform)

<img src="./Doc/ReadmeFigure/CMT-LandScape.png" width="200px"><img src="./Doc/ReadmeFigure/MaT-LandScape.png" width="200px"><img src="./Doc/ReadmeFigure/CpMT-LandScape.png" width="200px">

**MToP** is a MATLAB platform for evolutionary multitasking. Run benchmarks in the GUI, call an optimizer from another application, or let an LLM agent validate, run and replay experiments through JSON.

- 50+ multitask evolutionary algorithms for multitask optimization
- 50+ single-task evolutionary algorithms that can handle multitask optimization problems
- 200+ multitask optimization problem cases with real-world applications
- 150+ classical single-task optimization benchmark problems
- 20+ performance metrics covering single- and multi-objective optimization

### Get started

Start in the `MTO` directory in MATLAB.

| Goal | Entry point |
| --- | --- |
| Open the GUI | Run [`mto`](./MTO/mto.m). Existing `mto(algorithms,problems,...)` calls still run experiments. |
| Use the MATLAB API | Run [`mto_setup`](./MTO/mto_setup.m) once per session to add the platform folders. |
| Explore examples | Open [`cmd_examples.m`](./MTO/cmd_examples.m) and run one section at a time. |

This short experiment runs in memory and checks one repetition.

```matlab
mto_setup();
p = struct('Name','CMT1','N',16,'maxFE',384);
D = mto_run({'MFEA','MFDE'},p,'Reps',3,'GlobalSeed',2333,'SaveDec',true);
T = mto_table(mto_metric(D,'Obj'),'Show','Mean&Std');
disp(T.DisplayData);
check = mto_replay(D,'Algorithms','MFEA','Reps',1);
disp(check.Matched);
```

- **LLM agents** can call `mto_agent()` to discover the interface. [Run a JSON experiment and analysis](./Doc/Agent.md).
- **External applications** can pass functions, bounds and constraints directly to [`mto_solve`](./Doc/Applications.md). Use `mto_evaluate` to call benchmarks from your own solver.
- **Existing experiments** can be inspected, combined and analyzed without rerunning them. [Check source metadata and replay conditions](./Doc/Reproducibility.md).
- **Custom extensions** can keep their 1.x entry points. Solvers that index past generations must [enable full history](./Doc/Migration-1x.md#access-earlier-generations). See the [migration guide](./Doc/Migration-1x.md) and [multi-objective reference settings](./Doc/References.md).

### 📄 Documents

[**[Paper]**](https://dl.acm.org/doi/10.1145/3812535)
: Paper introducing MToP in detail.

[**[User Guide]**](./Doc/User-Guide.md)
: Brief guide on how to use MToP.

[**[Command-Line API]**](./Doc/Command-Line.md) — Run experiments, process MAT files and generate GUI-style reports from MATLAB or a batch job.

[**[Code organization and migration]**](./Doc/Migration-1x.md#where-code-lives) — Find shared operators, private helpers and the code behind experiments, archives and replay.

[**[Algorithms]**](./Doc/Algorithms.md)
: Algorithms by objective and task type, with years, venues, source links, and inline BibTeX.

[**[Problems]**](./Doc/Problems.md)
: Benchmarks and applications, with years, venues, problem-class links, and inline BibTeX.

[**[Metrics]**](./Doc/Metrics.md)
: Performance metrics with optimization directions, source links, and inline BibTeX.

### 💿 Data

In order to enhance reproducibility and avoid unnecessary repeated experiments, we provide the experimental data of algorithms on benchmark suites over 30 independent runs under fixed random seeds:

[**[Google Drive]**](https://drive.google.com/drive/folders/1IpwXNuOYcnpC3IXbAx3VnLGVV899k3bG?usp=share_link) /
[**[Hugging Face]**](https://huggingface.co/datasets/intLyc/MToP-MTOData/tree/main) /
[**[Baidu Netdisk]**](https://pan.baidu.com/s/1Pk06fBj_4gidkiZe4f1Oww?pwd=mtop)

### Requirements

- MATLAB R2022b or later.
- Statistics and Machine Learning Toolbox. MToP algorithms, problems, and metrics use functions such as `pdist2`, `mvnpdf`, `ranksum`, and `lhsdesign`.
- Parallel Computing Toolbox is optional and is only needed when parallel experiment or metric calculation is enabled.
- Some problem suites have additional dependencies. See [native benchmark setup](./Doc/Command-Line.md#native-benchmarks) for CEC binaries. Policy-search problems require a compatible Python environment and the packages listed in their local `requirements.txt`.


## Copyright

> Copyright (c) Yanchi Li. You are free to use the MToP for research purposes. All publications which use this platform should acknowledge the use of MToP and cite as "Y. Li, W. Gong, T. Zhang, F. Ming, S. Li, Q. Gu, and Y.-S. Ong, MToP: A MATLAB Benchmarking Platform for Evolutionary Multitasking, ACM Trans. Evol. Learn. Optim., vol. 6, no. 3, Art. 23, pp. 1–30, Sep. 2026"

```bibtex
@article{Li2026MToP,
  address   = {New York, NY, USA},
  articleno = {23},
  author    = {Li, Yanchi and Gong, Wenyin and Zhang, Tingyu and Ming, Fei and Li, Shuijia and Gu, Qiong and Ong, Yew-Soon},
  doi       = {10.1145/3812535},
  issn      = {2688-299X},
  journal   = {ACM Transactions on Evolutionary Learning and Optimization},
  month     = sep,
  number    = {3},
  numpages  = {30},
  pages     = {1--30},
  publisher = {Association for Computing Machinery},
  title     = {{MToP}: A {MATLAB} Benchmarking Platform for Evolutionary Multitasking},
  volume    = {6},
  year      = {2026}
}
```

## Contact Us

*Email: <int_lyc@cug.edu.cn>*

*QQ Group: 862974231*

<img src="./Doc/ReadmeFigure/MToP-QQ-Group.jpg" width="150px">

## Release Highlights of MToP v2.0

**LLM agents and external applications**

- [`mto_agent`](./Doc/Agent.md) lets agents discover algorithms, problems and parameters, validate configurations, run benchmarks and generate reports through JSON. Jobs that write files also save a manifest with the request, warnings and output paths.
- [`mto_solve`](./Doc/Applications.md) accepts objectives, bounds and constraints from an external application. Use `mto_run` for comparisons or `mto_evaluate` to test your own solver on MToP benchmarks.

**Reproducible experiments and data compatibility**

- GUI and command-line experiments now record parameters, known seeds, checkpoint evaluation counts and code versions in `MTOData.Meta` by default. Right-click a dataset in the GUI to **View Metadata**, or [inspect and replay](./Doc/Reproducibility.md) selected runs from MATLAB.
- [Merge and split](./Doc/Command-Line.md#combine-runs-across-versions) historical and new `MTOData` by problem, algorithm or repetition. MToP aligns matching configurations, keeps unmatched runs in separate groups and preserves decisions, absolute scores such as `HV_RefPoint` and available plots through repeated splits and merges.
- Seeded serial and parallel runs now use Threefry. The same seed can yield different results across releases. See [changes affecting earlier results](./Doc/Reproducibility.md#changes-affecting-earlier-results).

**Command line, GUI and analysis**

- The [MATLAB API](./Doc/Command-Line.md) provides GUI-style plots, statistical tests, tables and batch exports. [Run options](./Doc/Command-Line.md#run-options) such as `Parallel` and `GlobalSeed` work alongside existing `mto(...)` and `MTO_CMD(...)` calls.
- [Check reference fronts and HV points](./Doc/References.md) with `mto_reference`. The GUI, MATLAB API and agents require a known front for IGD and support task-specific fixed HV points for new and archived experiments.
- Filter algorithms by year, combine task filters and stop paused runs in the GUI. Both interfaces support [Holm corrections](./MTO/Shared/Statistics/README.md) for Wilcoxon and Friedman comparisons and exact four-objective hypervolume.

**New algorithms and benchmarks**

- Added [GemNES](./MTO/Algorithms/Multi-task/Many-task/GemNES/GemNES.m) for many-task optimization, AMES-RET, ATNG-SNES, AMTES-KG, ABoKTDE and AMFEA for asynchronous task streams, and AMTEA-MS and GL-LERC for sequential transfer.
- [MaT-Brax](./MTO/Problems/Policy%20Search/MaT-Brax/Readme.md) adds 10 continuous-control tasks with vectorized policy evaluation in JAX and Brax.

**Performance and fixes**

- Reduced startup and checkpoint memory overhead. Large experiment files switch automatically to MAT v7.3. Native benchmarks locate data from other working directories. The [migration table](./Doc/Migration-1x.md#shared-functions) lists replacements for deprecated [1.x helpers](./MTO/Compatibility/).
- MaT-Gym now uses all weights between hidden layers, and MaT-Brax excludes padded rollouts from observation statistics.
- Fixed parameter handling, training function conflicts, small-population indexing and CMO-LKT mutation. Corrected constraint learning, CEC17-CSO batch evaluations and [sensor coverage HV points](./Doc/References.md#sensor-coverage-problems). Check [which experiments need a new run](./Doc/Reproducibility.md#changes-affecting-earlier-results) before comparing releases.

## Release Highlights of MToP v1.11

**New Algorithms:** 🆕

- MMTO-ETA (Multi-objective Multi-task TAI 2026)
- LES (Single-objective Single-task ICLR 2023)
- ABOM (Single-objective Single-task ICLR 2026)
- KR-AMTEA (Single-objective Stream-task TSMC 2026)
- AEMEA, AMTEA-AD, AMTEA-SaO, AMaTDE, and AAEMTO (Single-objective Stream-task variants)

**New Problems:** 📊

- AMTSO-Case1 and AMTSO-Case2, each containing nine asynchronous multitasking problem cases
- AMaTSO10 for asynchronous many-task optimization
- APKACP-10 and APKACP-20 for asynchronous planar robotic arm control, with reproducible instances generated from seeds

**New Features & Enhancements:** ✨

- Introduce the **Stream-task** category with FE-based task arrivals, per-task evaluation budgets, and a reusable `StreamAlgorithm` base class
- Extract GUI plotting functions into `GUI/PlotFunctions` and centralize markers, fonts, colors, and line settings in `PlotStyle.m`
- Improve batch parameter editing with current and mixed values, disabled fields for unavailable parameters, and a resizable dialog
- Refactor result recording around FE checkpoints and improve result consistency between GUI and command-line experiments

**Optimizations and Bug Fixes:** ⚡

- Consolidate boundary handling, metric computation, and problem initialization to simplify maintenance
- Improve data merging, splitting, precision adjustment, and downsampling while preserving source datasets and keeping `Obj`, `CV`, and `Dec` aligned
- Preserve compatible absolute metric caches, discard relative caches after data processing, and correct relative metric flags for NBR, UV, and MTS
- Align stream-task convergence histories with each task's own evaluation progress and refresh only changing task populations
- Improve subplot layouts, task previews, and Pareto plotting, including single-individual populations and more tasks or algorithms than available colors
- Improve GUI error details and control recovery, and clear stale table highlights when restarting experiments
- Fix numerical stability issues involving covariance matrices, zero-length transfer vectors, and LES fitness normalization


<details><summary><strong>Older Release Highlights (Click to Expand)</strong></summary>

## Release Highlights of MToP v1.10

**New Algorithms:** 🆕
- MES-RET (Single-objective Many-task ICML 2026)
- MMTO-TGT (Multi-objective Multi-task TEVC 2026)
- EMT-MSKT (Multi-objective Multi-task TSMC 2026)

**New Features & Enhancements:** ✨
- Adopt penalty methods to improve boundary handling for ES
- Introduce a data length reduction function in the Data Process Module
- Enhance Hypervolume (HV) and HV_CMT calculations, including the addition of the `HV_RefPoint` function
- Refactor Evolution Strategies (e.g., MTES, OpenAI-ES) with SGD, Adam optimizer, and learning rate/sigma decay
- Enhance command-line usage examples to support direct plotting

**Documentation:** 📄
- Update the User Guide and provide a Chinese version
- Add comprehensive algorithm, problem, and metric reference tables, alongside new guideline figures
- Update MToP's copyright and publication references to 2026

**Optimizations and Bug Fixes:** ⚡
- Fix population size processing bugs on tasks with different objectives
- Fix Pareto Front drawing issues when dimensions > 3
- Optimize and simplify evaluation logic, fitness ranking, and context menus
- Handle missing `IsRelative` fields dynamically in metrics results to improve data merging stability


## Release Highlights of MToP v1.9

**New Algorithms:** 🆕
- DTSKT (Single-objective Many-task TSMC 25)
- MTEA-PAE (Single-objective Multi-task ASOC 25)
- MO-MTEA-PAE (Multi-objective Multi-task ASOC 25)
- EMTO-AI (Single-objective Multi-task TETCI 24)

**New Problems:** 📊
- STOP-G (Many-task optimization problems TCYB 2025)

**New Features:** ✨
- Global **random seed control** using rng(seed + rep -1) for better reproducibility
- Add **IOHanalyzer** data type export to support more analysis tools
- Add option to **save best decision variables** during optimization
- Add competitive and constrained buttons to Experiment module for enhanced problem type support
- Add context menus component for **batch editing of problem public parameters** with dedicated editing dialog (thanks @Zhizhou-Geng)
- Integrate refresh functionality into right-click context menu with keyboard shortcuts

**Optimizations and Improvements:** ⚡
- Refactor constraint handling logic with full constraint support
- Add Evaluation method to Problem class for flexible evaluation
- Improve GUI display and user interface responsiveness
- Change relative data load path for improved file management
- Improve Experiment module buttons display and ordering
- Update CMA-ES related algorithms to follow official implementation
- Algorithm reloading now triggers automatically when clicking Add button

## Release Highlights of MToP v1.8

- New Algorithm: SSLT (Single-objective Multi-task KBS-25)
- New Problems: MGA_DSM_GTOP and MGA-GTOP (Multi-task Global Trajectory Optimization Problem)
- Add the Friedman test for statistical analysis
- Add Convergence range drawing with 95% confidence interval
- Improve the GUI tooltip and description
- Fix some bugs

## Release Highlights of MToP v1.7

- New Algorithms: 
  - RVC-MTEA (Competitive Multi-objective Multi-task TEVC-24)
  - MTEA-DCK (Multi-objective Multi-task TSMC-S-25)
  - MFEA-VC (Single-objective Multi-task ASOC-24)
  - CMO-LKT (Constrained Single-objective Multi-task TSMC-S-25)
- New Problems:
  - CMOMT Benchmark (Competitive Multi-objective Multi-task TEVC-24)
  - MOSCP2 (Competitive Multi-objective Sensor Coverage Problem)
  - OPF-CMOMT (Competitive Multi-objective Optimal Power Flow)
- Optimize 2D Pareto Front drawing
- Add competitive multi-objective multi-task metric IGD-CMT and HV-CMT
- Update MTS metric with convergence for HV, IGD, and IGD+
- Fix MFEA-GHS domain adaptation bug
- Fix LDA-MFEA data size reduce method
- Fix NaN bug in IGD and IGD+ calculation

## Release Highlights of MToP v1.6

- Fix the bug of multifactorial algorithms run in many-task problems
- New Algorithm: 
  - TNG-NES (Single-objective Many-task TEVC24)
  - MTDE-ADKT (Single-objective Multi-task ASOC24)
  - AR-MOEA, MSEA (Multi-objective Single-task)
- New Problem: LSMaTSO (Large-scale many-task single-objective)

## Release Highlights of MToP v1.5

- Fix the bug when GUI parallel runs experiments with save Dec.
- New Algorithm: MTEA-HKTS (Single-objective Multi/Many-task INS24)
- New Problem: Multi-objective sensor coverage problem

## Release Highlights of MToP v1.4

- **New features:**
  - **Draw dynamic Dec and Obj of populations during optimization in the Test Module**
  - **Pause and Stop buttons can now respond in time by clicking on both the Test and Experiment Module**
  - Figures sample numbers in the Test Module can be modified, and figures can be exported
  - Algorithm and Problem objects can be input in the command line running e.g. "mto(MFEA(), CMT1());"
- New Algorithms:
  - CEDA (Constrained Single-objective Multitask SWEC24)
  - MTEA-D-TSD (Multi-objective Multitask GECCO24)
  - Global-GA (Single-objective Single-task TEVC24)
  - KLDE and KLPSO (Single-objective Single-task TEVC23)
  - Other classical algorithms: RVEA (MO-ST), SMS-EMOA (MO-ST), IPOP-CMA-ES (SO-ST)
- New Problems:
  - Classical Single-Objective Functions with any dimension setting
- Fix some bugs.

## Release Highlights of MToP v1.3

- Newly added algorithms:
  - MTDE-MKTA (multi-objective multitask TEVC 2024) with application problems
  - KR-MTEA (multi/single-objective multitask INS 2023)
- Fix some bugs.

## Release Highlights of MToP v1.2

- Newly added algorithms:
  - TRADE (single-objective many-task TCYB 2023)
  - ASCMFDE (single-objective multitask TEVC 2021)
- Add error value type of WCCI20-MTSO
- Update Operator GA (SBX and polynomial mutation) with more advanced calculation methods. GA-based algorithms now have improved performance.

## Release Highlights of MToP v1.1

- The speed of experimental execution is significantly increased, brought by the simultaneous evaluation of whole population decision variables
- 3D task figures of 2-dimensional variables for un-/constrained single-objective multi-/many-/single-task optimization can be plotted in the test module
- Performance metrics can be displayed automatically based on the data type in the experiment module
- Newly added algorithms:
  - MKTDE (single-objective multi-task TEVC 2022)
  - CCEF-ECHT (constrained single-objective TSMC 2023)

</details>

## Related Websites

[*MTO Website*](http://www.bdsc.site/websites/MTO/index.html)
/
[*ETO Website*](http://www.bdsc.site/websites/ETO/ETO.html)

## Star History

<img src="https://api.star-history.com/svg?repos=intLyc/MTO-Platform&type=Date" width="500px">
