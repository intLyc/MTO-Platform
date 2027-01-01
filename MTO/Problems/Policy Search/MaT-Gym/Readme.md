# MaT-Gym: Many-Task Gymnasium Benchmark

**MaT-Gym** is designed for **Many-Task Reinforcement Learning (RL)** and **Evolutionary Multitasking** research. It bridges the numerical optimization capabilities of MATLAB with the extensive environment suite of Python's `gymnasium`.

## Key Features

* **18 Diverse Tasks**: Includes Classic Control, Box2D, and MuJoCo environments (e.g., `Ant-v5`, `Humanoid-v5`, `BipedalWalker-v3`).
* **Dynamic MLP Architecture**: The neural network policy depth and width are configurable via MATLAB hyperparameters.
* **Numerical Stability**: Implements **Welford’s Online Algorithm** for real-time observation normalization (z-score).
* **Controlled Randomness**: Random seeds are generated in MATLAB and passed to Python to ensure experimental reproducibility.
* **Vectorized Execution**: Supports `SyncVectorEnv` for high-throughput parallel evaluation of populations.

## Installation & Requirements

### Python Environment

1. Use a Python version supported by MATLAB and Gymnasium. The bridge has been tested with Python 3.11 and Gymnasium 1.2.2.
2. Install the required dependencies:
    ```bash
    pip install -r requirements.txt
    ```

### MATLAB Configuration (`pyenv`)

To allow MATLAB to call the Python scripts, you must configure the Python interpreter within MATLAB.

1. **Locate your Python Executable**:
   * Windows: `where python`
   * Linux/macOS: `which python`


2. **Set the Python Environment in MATLAB**:
    Run the following commands in the MATLAB Command Window:
    ```matlab
    % Replace with your actual path
    py_path = 'C:\Path\To\Your\Python\python.exe';
    % Configure pyenv
    pyenv('Version', py_path, 'ExecutionMode', 'OutOfProcess');
    % Verify configuration
    pe = pyenv;
    fprintf('Using Python version %s\n', pe.Version);
    ```

## Saving trained policies

Call `HandlePolicySearchResult` explicitly on the live objects as soon as
the run finishes. Keep the default incumbent reevaluation enabled. The
following example uses a small budget for one update.

```matlab
mto_setup
prob = MaT_Gym();
prob.N = 2;
prob.numRollouts = 1;
prob.maxFE = prob.T * prob.N;
algo = sep_MES_RET();
parRun(algo, prob, 2333);
[decFile, normFile] = HandlePolicySearchResult(algo, prob);
```

The default directory is `Data/<AlgorithmName>` under this problem's
folder. Pass a directory as the third argument to change it. Use separate
directories for concurrent writers. Keep the two MAT files together.

- `Dec` holds the real-valued policy weights with NaN padding.
- `normalizer` holds the environment name, network dimensions and the
  observation mean and standard deviation used to evaluate the weights.

The experiment archive returned by `mto_run` is separate from this pair.
Run `gym_render.py` from this folder to compare saved MLP policies
by environment name and render the best trial for each environment.
