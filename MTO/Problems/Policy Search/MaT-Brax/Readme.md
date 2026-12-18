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

Use Python 3.10 or later and install the supplied requirements:

```bash
python -m pip install -r requirements.txt
```

Install the appropriate JAX build separately when GPU acceleration is required.

### MATLAB Configuration (`pyenv`)

To enable MATLAB to call the JAX/Brax interface, you must configure the Python interpreter path within MATLAB.

Run the following in the MATLAB Command Window:

```matlab
% 1. Locate your Python executable (e.g., via 'where python' in terminal)
% Windows Example: 'C:\Users\Name\AppData\Local\Programs\Python\Python39\python.exe'
% Linux/Mac Example: '/usr/bin/python3'
py_path = '/usr/bin/python3';

% 2. Set the environment
pyenv('Version', py_path);

% 3. Verify loading
if count(py.sys.path, '') == 0
    insert(py.sys.path, int32(0), '');
end
disp('Python environment configured successfully.');

```

## Saving Trained Policies

The shared `HandlePolicySearchResult.m` utility under `MTO/Problems/Policy Search` performs this output for both `MaT_Brax` and `MaT_Gym`. The current MToP `Algorithm` base class already calls the utility. If you use an older or customized base class, add this call near the end of `notTerminated`, after updating the generation state and invoking the status callback:

```matlab
drawnow('limitrate');
Algo.Check_Status_Fn();

HandlePolicySearchResult(Algo, Prob);
```

Ensure that `MTO/Problems/Policy Search` is on the MATLAB path. The utility returns immediately for unrelated problems, prints the current best reward for every Brax task, and saves the final output once `Algo.FE >= Prob.maxFE`.

The generated files are:

* `<ProblemFolder>/Data/<AlgorithmName>/<AlgorithmName>_Dec_<timestamp>.mat`, containing the real-valued policy parameters as `Dec`.
* `<ProblemFolder>/Data/<AlgorithmName>/<AlgorithmName>_Normalizer_<timestamp>.mat`, containing observation mean/std and network architecture as `normalizer`.
