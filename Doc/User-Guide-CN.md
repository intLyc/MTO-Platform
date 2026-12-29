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
D = mto_run({'MFEA','MFDE'},p,'Reps',3,'Global_Seed',2333);
check = mto_replay(D,'Algorithms',1,'Reps',1);
disp(check.Matched);
```

原有的命令行调用方式继续可用。

```matlab
mto({MFEA, MFDE},{CMT1, CMT2})
mto({MFEA, MFDE},{CMT1, CMT2}, 5, true, 100, false, 'MTOData.mat', 2333)
mto({MFEA, MFDE},{CMT1, CMT2}, 'Reps', 5, 'Par_Flag', true)
```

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

### 添加问题

1. 继承 `Problem` 文件夹下的 **Problem.m** 类
2. 实现方法：

```matlab
function Tasks = setTasks()
```

3. 在第二行添加标签：

```
<Multi-task/Many-task/Single-task> <Multi-objective/Single-objective> <None/Competitive/Constrained>
```

4. 可参考 `CEC17_MTSO` 或 `MTMO_Instance1`。

### 添加指标

1. 继承 `Metric` 文件夹下的 **Metric.m** 类
2. 第二行添加标签：`<Metric>`
3. 可参考 `Obj.m` 和 `IGD.m`。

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
* **运行:** 点击 **Start**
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

   * 点击 **Add** 添加算法到 Selected Algorithms
   * 展开并双击修改参数或算法名称
   * 可多选，右键全选

3. **问题选择:**

   * 点击 **Add** 添加问题到 Selected Problems
   * 展开并双击修改参数或问题名称
   * 可多选，右键全选

4. **开始 / 暂停 / 停止**

   * 点击 **Start** 开始运行
   * 点击 **Pause** 暂停，再点击 **Resume** 继续
   * 点击 **Stop** 终止

5. **表格统计:**

   * 显示指标并绘制收敛图 / Pareto 前沿
   * 数据类型: 平均值, 平均值&标准差, 标准差, 中位数, 最优, 最差
   * 统计测试: 无, Wilcoxon, Friedman
   * Wilcoxon 检验用各次运行结果判断显著性。检验显著时，`+` 和 `-` 分别表示当前表格统计量优于和劣于 Base，比较时使用格式化前的数值，Mean&Std 取均值。检验不显著或数值相等时标 `=`，无法检验时留空。
   * 高亮数据: 无, 高亮最优, 高亮最优&最差
   * 点击 **Save** 保存表格数据

6. **读取 / 保存数据**

   * 点击 **Save Data** 保存实验数据
   * 点击 **Load Data** 读取保存的数据

### 3. 数据处理模块

<img src="./ReadmeFigure/DataProcess.png" width="600px">

1. **读取数据:** 点击 **Load Data** 将数据加入 Data Tree
2. **删除数据:** 选中数据点击 **Delete Data**
3. **保存数据:** 选中数据点击 **Save Data**
4. **数据分割:** 按 Reps / 算法 / 问题
5. **数据合并:** 按 Reps / 算法 / 问题

旧版和新版的 `MTOData` 可以一起加载。GUI 按数据树顺序合并，自动对齐其他维度中配置相符的条目。只有部分数据匹配时，数据树会显示多个分组并标明输入编号，各组都能保存、拆分和再次合并。例如按算法合并 20 次和 30 次重复实验时，匹配的 20 次合成一组，多出的 10 次单独保留。若一组已记录的种子完整、唯一且是另一组的子集，则按种子对齐，否则沿用记录顺序。配对检验前请核对对应关系。

GUI 合并时沿用组内最短历史长度的采样规则，拆分无法恢复已舍弃的中间时点。建议保留原文件，或通过[命令行接口](./Command-Line.md#combine-runs-across-versions)设置 `'PreserveHistory',true` 保留各次实验的全部记录。部分数据未保存决策变量时，合并结果将已有的决策保存在 `Meta.PartialDec`，拆出全部含决策的分片时恢复 `Results.Dec`。独立采样的旧决策序列保留原值。

新实验默认沿用原字段。在 MATLAB 中执行 `setpref('MToP','SaveMeta',true)` 可让 GUI 额外记录版本、实验设置和已指定的随机种子。该设置跨会话保留，改为 `false` 即可关闭。命令行可单次传入 `'Save_Meta',true`。具体用法见[跨版本数据处理](./Command-Line.md#combine-runs-across-versions)。

---

## 小贴士

* 可根据问题类型选择对应算法处理多任务/大规模多任务问题
* 并行标志仅对独立重复有效
* 请在计算指标数据后保存数据
