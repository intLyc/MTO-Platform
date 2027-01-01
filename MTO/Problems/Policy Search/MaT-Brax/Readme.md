# MaT-Brax: Many-Task Brax Benchmark

MaT-Brax connects MToP algorithms in MATLAB to continuous-control environments from Brax. Candidate policies are evaluated in vectorized JAX rollouts, and online Welford statistics normalize observations throughout optimization.

## Tasks

`MaT_Brax.m` and `brax_runner.py` define the same ten tasks in the paper order:

1. `inverted_pendulum`
2. `inverted_double_pendulum`
3. `reacher`
4. `pusher`
5. `swimmer`
6. `halfcheetah`
7. `hopper`
8. `walker2d`
9. `ant`
10. `humanoid`

## Paper Configuration and Budget

- Policy network: four hidden layers with 32 units per layer and `tanh` activations.
- Samples per task update: 50.
- Rollouts per function evaluation: 5 independent rollouts.
- Maximum episode horizon: 1,000 environment steps.
- Function-evaluation budget: 50,000 per task.
- Independent runs reported in the paper: 10.

In MToP, `Prob.maxFE` is the budget summed across all tasks. MaT-Brax consequently sets `Prob.maxFE = 10 x 50,000 = 500,000`. Both sampled policies and incumbent reevaluations count toward this shared threshold. A function evaluation is one policy evaluated by its mean return over five rollouts, so the nominal all-task budget corresponds to 2,500,000 rollout episodes.

## Files

- `MaT_Brax.m`: task definitions, policy serialization, budget settings, and the MATLAB evaluation interface.
- `brax_runner.py`: vectorized Brax rollout evaluation and Welford-statistics accumulation.
- `requirements.txt`: Python dependencies for the bridge.

## Installation and Requirements

### Python Environment

Use a Python version supported by MATLAB and Brax. The bridge has been tested with Python 3.11, Brax 0.13.0 and JAX 0.8.1.

```bash
python -m pip install -r requirements.txt
```

Install the appropriate JAX build separately when GPU acceleration is required.

### MATLAB Configuration (`pyenv`)

To enable MATLAB to call the JAX/Brax interface, you must configure the Python interpreter path within MATLAB.

Run the following in the MATLAB Command Window:

```matlab
% 1. Locate your Python executable (e.g., via 'where python' in terminal)
% Windows Example: 'C:\Users\Name\AppData\Local\Programs\Python\Python311\python.exe'
% Linux/Mac Example: '/usr/bin/python3'
py_path = '/usr/bin/python3';

% 2. Set the environment
pyenv('Version', py_path, 'ExecutionMode', 'OutOfProcess');

% 3. Verify loading
if count(py.sys.path, '') == 0
    insert(py.sys.path, int32(0), '');
end
disp('Python environment configured successfully.');

```

## Saving trained policies

Call `HandlePolicySearchResult` explicitly on the live objects as soon as
the run finishes. Keep the default incumbent reevaluation enabled. The
following example uses a small budget for one update.

```matlab
mto_setup
prob = MaT_Brax();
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
Run `brax_render.py` from this folder to compare saved policies
by environment name and render the best trial for each environment.
