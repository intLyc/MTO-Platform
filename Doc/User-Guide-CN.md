# 🧭 MTO 平台用户指南（中文版）

[→ English Guide](./User-Guide.md)

[![](https://img.shields.io/badge/Matlab-%3E%3DR2022b-blue)](#)
[![](https://img.shields.io/badge/License-学术用途-green)](#)

## 快速上手

### 运行 MTO 平台

在 MATLAB 中进入 `MTO` 目录，按用途选择入口。

| 用途 | 操作 |
| --- | --- |
| 打开图形界面 | 运行 [`mto`](../MTO/mto.m) |
| 使用命令行 | 每个 MATLAB 会话先运行一次 [`mto_setup`](../MTO/mto_setup.m)，加载平台路径后即可调用算法和问题 |
| 查看示例 | 打开 [`cmd_examples.m`](../MTO/cmd_examples.m)，按需运行单个示例 |

已有实验数据可直接用 `mto_load` 读取，再用 `mto_report` 生成统计表和图形。完整参数与示例见[命令行接口指南](./Command-Line.md)。

v2.0 支持用 [JSON 接口](./Agent.md)发现、检查和执行实验。通过 [外部应用接口](./Applications.md) 可以直接传入目标函数、上下界和约束。用 [复现接口](./Reproducibility.md) 检查已有数据或按种子重跑部分记录。下例只在内存中执行。

```matlab
mto_setup();
p = struct('Name','CMT1','N',16,'maxFE',384);
D = mto_run({'MFEA','MFDE'},p,'Reps',3,'GlobalSeed',2333);
check = mto_replay(D,'Algorithms',1,'Reps',1);
disp(check.Matched);
```

新脚本推荐使用 `Parallel`、`ResultsNum`、`SaveDec`、`SaveMeta`、`SaveName` 和 `GlobalSeed`。原来的 `Par_Flag` 等[参数名](Command-Line.md#run-options)及位置参数继续可用。同一项只写一种名称。自定义算法和问题可以沿用原方法与属性名，历史数据无需转换。若算法或回调按代次读取历史，请按[迁移手册](Migration-1x.md#access-earlier-generations)在构造函数中设置 `KeepAllHistory = true`。

```matlab
mto({MFEA, MFDE},{CMT1, CMT2})
mto({MFEA, MFDE},{CMT1, CMT2}, 5, true, 100, false, 'MTOData.mat', 2333)
mto({MFEA, MFDE},{CMT1, CMT2}, 'Reps', 5, 'Parallel', true)
```

以上调用默认记录 `MTOData.Meta`。如需在单次实验中关闭，请使用名称值参数并传入 `'SaveMeta',false`。

### 添加算法

1. 继承 `Algorithms` 文件夹下的 **Algorithm.m** 类
2. 实现方法：

```matlab
function run(Algo, Prob)
```

3. 在第二行添加标签：

```
<Multi-task/Many-task/Single-task> <Multi-objective/Single-objective> <None/Competitive/Constrained>
```

4. 可参考 `MFEA` 或 `MO-MFEA` 实现。

已有算法可以继续使用 `Evaluation` 和 `notTerminated`。新代码可用 `evaluatePopulation` 评价归一化决策并累计 FE，用 `recordAndCheckProgress` 记录当代结果并检查终止条件。只查询剩余总预算可用 `hasEvaluationBudget`，它不会记录结果。[Compatibility](../MTO/Compatibility/) 目录中的 1.x 公共函数旧名已弃用，将在未来版本停止支持。升级后请执行一次 `mto_setup()`，按[迁移手册](Migration-1x.md#shared-functions)逐步替换。这项变更不影响 `mto`、`MTO_CMD`、基类扩展方法或历史 `MTOData`。

用 `mto_info('AEMEA','Algorithms')` 查看 `ParameterSchema` 中的键、别名、类型和可选值。自定义类可以声明常量 `ParameterKeys`，使显示文字与调用参数分开。批量修改维数与 `maxFE` 时，平台保留用户明确输入的预算。只改维数时，仍按问题自身的规则确定预算。

### 添加问题

1. 继承 `Problems` 目录下的 [Problem](../MTO/Problems/Problem.m) 类。
2. 在以下方法中设置问题对象的任务属性。

```matlab
function setTasks(Prob)
```

3. 在第二行添加标签：

```
<Multi-task/Many-task/Single-task> <Multi-objective/Single-objective> <None/Competitive/Constrained>
```

4. 可参考 `MTMO_Instance1`。多目标问题可用 `getOptimum` 提供可信前沿，用 `getRefPoint` 提供固定 HV 点。二者可以同时提供，也可以都省略。已有类见 [1.x 迁移手册](Migration-1x.md)。

### 添加指标

1. 在 `MTO/Metrics` 下编写函数 `result = MetricName(MTOData, varargin)`。
2. 在第二行按适用范围填写标签。可参考 `Obj.m`、`IGD.m` 和[指标实现说明](../MTO/Metrics/README.md)。

### 多目标评价与参考设置

测试模块和自动报告优先使用所有任务均适用的指标。每个任务都有可信前沿时使用 IGD，缺少前沿但固定点均有效时使用 `HV_RefPoint`，其余情况使用相对 HV。即使没有前沿，仍能查看种群。明确指定的指标无法计算时会列出受影响的任务。

打开旧数据时，平台直接读取各任务已保存的固定点。即使 `Fnc` 为空，只要参考点有效，就能选择 **HV-RefPoint**，无需先加载参考文件。已有分数会优先复用。单个固定点不能作为 IGD 的参考前沿。只提供固定点的新问题可以继承 `HVPointProblem`，只实现 `getRefPoint`。

实验模块的指标菜单会过滤不可用项，旧缓存也受相同检查。单个问题各任务的目标数相同时，可用 **Set HV point...** 输入一个 JSON 数组，例如 `[110,70]`。用 **Load reference...** 加载逐任务配置，用 **Clear reference** 恢复归档设置。覆盖只影响当前分析，保存数据时保留原参考和缓存。命令行可用 `[refs,info] = mto_reference(D)` 查询，详见[示例和诊断](References.md)。

标准 MOSCP2 的第 3、4 个任务用旧点 `[80,40]` 计算 HV 时只能得到零。新实验这两个任务改用 `[110,70]`，前两个任务保持原点。旧档如保存了目标种群，可加载[逐任务配置](Examples/MOSCP2-Reference.json)统一重算，无需重跑算法。按算法或重复次数合并新旧默认配置时，平台用修正后的点比较，拆回各来源时恢复原参考点和已保存的分数。

---

## 模块介绍

### 1. 测试模块

<img src="./ReadmeFigure/MTO-Platform%20Test%20Module.png" width="300px">
<img src="./ReadmeFigure/MTO-Platform%20Test%20Module%202.png" width="300px">
<img src="./ReadmeFigure/MTO-Platform%20Test%20Module%203.png" width="300px">
<img src="./ReadmeFigure/MTO-Platform%20Test%20Module%204.png" width="300px">

<img src="./ReadmeFigure/Test-Problem.png" width="600px">
<img src="./ReadmeFigure/Test-Parameter.png" width="600px">

* **算法选择:** 选择算法并展开，可双击修改参数
* **问题选择:** 选择问题并展开，可双击修改参数
* **运行**　筛选只更新候选列表。选定算法或问题后，对应的参数树才会更新。**Start** 使用两棵树中已载入的对象，因此可以保留单任务算法，再选择多任务问题。
* **查看图像:**

  * 问题 1D 图（归一化 / 原始）
  * 问题 2D 图（归一化 / 原始）
  * 可行域 2D 图
  * 收敛图
  * Pareto 前沿

### 2. 实验模块

<img src="./ReadmeFigure/MTO-Platform%20Experiment%20Module.png" width="300px">
<img src="./ReadmeFigure/MTO-Platform%20Experiment%20Module%202.png" width="300px">
<img src="./ReadmeFigure/MTO-Platform%20Experiment%20Module%203.png" width="300px">

<img src="./ReadmeFigure/Exp-Flow.png" width="600px">

1. **参数设置:**

   * Repetitions: 独立重复次数
   * Data Length: 收敛数据长度
   * Save Dec: 保存决策变量标志
   * Parallel: 并行执行标志

2. **算法选择:**

   * 双击一个算法，或多选后点击 **Add**。右键已添加的算法，用 **Move Up / Move Down** 调整顺序。
   * 展开并双击修改参数或算法名称
   * 可多选，右键全选

3. **问题选择:**

   * 双击一个问题，或多选后点击 **Add**。右键已添加的问题可调整顺序或批量编辑公共参数。
   * 展开并双击修改参数或问题名称
   * 可多选，右键全选

4. **开始 / 暂停 / 停止**

   * 点击 **Start** 开始运行
   * 点击 **Pause** 暂停，再点击 **Resume** 继续
   * 点击 **Stop** 终止

5. **表格统计:**

   * 选定指标后，在表格中选中要绘制的区域。切换指标或重新加载数据后需重新选择。旧档只有分数时，平台会尝试根据原始结果补图。若重算值无法与表中分数核对，平台会保留原表并提示原因。
   * 在第一行用 **Metric** 选择指标，**Format** 设置显示精度，**Summary** 选择均值、均值和标准差、标准差、中位数、最优值或最差值。
   * **Stat. test** 可选 Wilcoxon、Friedman 或不检验。**Baseline** 指定对照算法，**Highlight** 设置高亮方式。
   * Wilcoxon 检验用各次运行结果判断显著性。检验显著时，`+` 和 `-` 分别表示当前表格统计量优于和劣于 Base，比较时使用格式化前的数值，Mean&Std 取均值。检验不显著或数值相等时标 `=`，无法检验时留空。
   * 第二行显示数据来源。鼠标停在文件名上可查看完整路径。`stored metric` 表示使用数据中保存的指标，`reference override` 表示使用本次分析指定的参考值。
   * 收敛曲线与表格均值都忽略缺失的评分。每个检查点至少有两次有效观测时才绘制置信区间。
   * 点击 **Export** 保存表格。运行时勾选 **Save Dec** 后，可选 **Best Dec/PopDecs (mat)** 导出每行最优记录的决策。最小化指标取最小值，最大化指标取最大值。多次重复实验的可行率 FR 只有汇总值，请改选有逐次得分的指标。若保存了最终种群大小，导出时会去掉用于补齐数组的个体。部分行没有有限得分时，确认继续会将对应单元格留空。全部无效时不生成文件。

6. **读取 / 保存数据**

   * 点击 **Save Data** 保存实验数据。大文件会自动使用 MAT v7.3。请预留临时副本所需的磁盘空间，加载时仍需容纳完整数据的内存。
   * 新实验默认在 `MTOData.Meta` 中记录[元数据](Reproducibility.md)。勾选 **Rand Seed** 后会记录每次重复实验的种子。在 MATLAB 中执行 `setpref('MToP','SaveMeta',false)` 可关闭 GUI 的元数据记录。设置跨会话保留，改为 `true` 可重新开启。
   * 点击 **Load Data** 读取保存的数据。
   * 打开、保存、导出和加载参考文件共用上次确认的目录。取消不会更新记录。首次使用或外置盘未连接时回到 `MTO`。MToP 在 MATLAB 的标准文件选择框打开时临时隐藏，选择或取消后自动恢复。

### 3. 数据处理模块

<img src="./ReadmeFigure/DataProcess-GUI.png" width="760px" alt="将 CMT 数据按算法拆为两份，再合并为一份">

图中将 CMT 按算法拆为 MFEA 和 MFDE 两份，再选中这两份，点击 **Merge by** 下的 **Algorithm**。原始数据和中间结果都保留在树中。[旧版操作示意图](./ReadmeFigure/DataProcess.png)可供对照。

1. **读取与选择**　点击 **Load Data** 加载一个或多个 MAT 文件。根节点显示问题数 P、算法数 A、重复次数 Reps 和检查点数 CP。展开可查看名称、决策变量和已保存的指标。点击任一明细行即选中整份数据，同一份只计一次。右键点击数据集，选择 **View Metadata** 查看种子、实际评价次数、数据处理记录和重放条件。合并后的各个来源会列出对应的问题、算法和重复编号。没有元数据的旧文件仍可正常使用。
2. **拆分与合并**　用 **Up / Down** 调整顺序，在 **Split by** 或 **Merge by** 下选择 Reps、Algorithm 或 Problem。处理后选中新结果，星号表示尚未保存。混合单目标与多目标时，先按问题拆开再查看 Pareto 指标。
3. **精度与检查点**　**Adjust Precision** 对目标值和约束违反值舍入。输入 `-4` 表示保留四位小数，很小的违反值可能变为零。未变化的记录保留原始绝对指标。若部分评分无法重算，状态栏会提示。**Reduce** 只处理超过检查点上限的数据集。
4. **保存与移除**　双击根节点可更改显示名。**Save Data** 单选时另存为文件，多选时选择一次目录，重名自动编号。**Remove** 只从树中移除数据，磁盘文件不变。

旧版和新版的 `MTOData` 可以一起加载。GUI 按数据树顺序合并，自动对齐其他维度中配置相符的条目。只有部分数据匹配时，数据树会显示多个分组并标明输入编号，各组都能保存、拆分和再次合并。例如按算法合并 20 次和 30 次重复实验时，匹配的 20 次合成一组，多出的 10 次单独保留。各匹配组独立对齐种子。完整、唯一的种子序列与另一序列相同或为其子集时，即使顺序不同也能配对。种子不同、缺失、重复或只有部分重叠时，仍按记录顺序合并。配对检验前请核对对应关系。匹配的任务可从其他输入补全缺失的参考信息。单个 HV 点不能作为 IGD 的真实前沿。

检查点数不同时，GUI 会询问如何合并。默认的 **Use shortest** 按组内最短历史采样，拆分无法恢复已舍弃的中间时点。**Keep all** 保留每次实验的全部检查点，等同于[命令行接口](./Command-Line.md#combine-runs-across-versions)中的 `'PreserveHistory',true`。

部分数据未保存决策变量时，合并结果将已有的决策保存在 `Meta.PartialDec`，拆出全部含决策的分片时恢复 `Results.Dec`。独立采样的旧决策序列保留原值。

合并、拆分和缩减历史时，`HV_RefPoint`、目标值等绝对指标随对应记录保留。部分文件未计算某个指标时，已有结果保存在 `Meta.PartialMetrics`，拆出覆盖完整的分片后可直接使用。即使各文件都有分数表，只有部分来源保存的曲线和前沿也会随相应分片保留。旧自定义表缺少 `IsRelative` 标记时也会保留，请按原始公式确认它是否适合跨组比较。相对 HV、排名和跨算法标准化分数需要依据新的比较范围重算。按重复次数拆合时，平台会重新汇总可行率 `FR`。

---

## 小贴士

* 可根据问题类型选择对应算法处理多任务/大规模多任务问题
* 并行标志仅对独立重复有效
* 请在计算指标数据后保存数据
