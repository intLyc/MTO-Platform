import glob
import os
import re
import sys
import warnings

import imageio
import jax
import jax.numpy as jnp
import numpy as np
import scipy.io

# Suppress Brax migration warnings
warnings.filterwarnings("ignore", category=UserWarning, module="brax")

from brax import envs
from brax.io import html, image

# =========================================================
# 1. Configuration
# =========================================================
DATA_ROOT = "./Data"  # Input directory for MATLAB data
OUTPUT_ROOT = "./Rendered"  # Output directory for rendered files

# Evaluation settings
FIXED_SEEDS = [42]  # , 123, 999]  # Fixed seeds for evaluation and rendering
DEFAULT_HIDDEN_SIZE = 32
DEFAULT_NUM_LAYERS = 4

# =========================================================
# 2. Helper functions for data cleaning and network definition
# =========================================================


def mlp_forward(params, obs, hidden_size, act_dim, obs_mean, obs_std, num_layers):
    """Run the MLP forward pass in JAX."""
    # 1. Normalize
    norm_obs = (obs - obs_mean) / (obs_std + 1e-6)
    norm_obs = jnp.clip(norm_obs, -5.0, 5.0)

    # 2. Unpack
    idx = 0
    b1 = params[idx : idx + hidden_size]
    idx += hidden_size

    middle_layers = []
    for _ in range(num_layers - 1):
        w_size = hidden_size * hidden_size
        w = params[idx : idx + w_size].reshape(hidden_size, hidden_size)
        idx += w_size
        b_size = hidden_size
        b = params[idx : idx + b_size]
        idx += b_size
        middle_layers.append((w, b))

    w_out_size = hidden_size * act_dim
    w_out = params[idx : idx + w_out_size].reshape(hidden_size, act_dim)
    idx += w_out_size
    b_out_size = act_dim
    b_out = params[idx : idx + b_out_size]
    idx += b_out_size

    obs_dim = obs.shape[-1]
    w1_size = obs_dim * hidden_size
    w1 = params[idx : idx + w1_size].reshape(obs_dim, hidden_size)

    # 3. Compute
    x = jnp.tanh(jnp.dot(norm_obs, w1) + b1)
    for w, b in middle_layers:
        x = jnp.tanh(jnp.dot(x, w) + b)
    logits = jnp.dot(x, w_out) + b_out

    return jnp.tanh(logits)


def sanitize_item(item):
    """Recursively extract a scalar from nested NumPy arrays."""
    if isinstance(item, np.ndarray):
        if item.size == 0:
            return None
        if item.ndim == 0:
            return item.item()
        if item.size == 1:
            return sanitize_item(item.flat[0])
        if item.dtype.kind in {"U", "S"}:
            return str(item[0])
    return item


def get_clean_env_name(raw_name_struct):
    """Extract the environment name from nested MATLAB character arrays."""
    val = raw_name_struct
    while isinstance(val, (np.ndarray, list, tuple)):
        if len(val) == 0:
            return "unknown"
        if isinstance(val, np.ndarray):
            val = val.flat[0]
        else:
            val = val[0]
    return str(val).strip()


def sanitize_numeric_array(data):
    """Convert a nested object array to a flat float32 array."""
    while True:
        if isinstance(data, (list, tuple)):
            if len(data) == 0:
                return np.array([], dtype=np.float32)
            data = data[0] if len(data) == 1 else np.array(data)
        elif isinstance(data, np.ndarray):
            if data.dtype == object:
                if data.size == 0:
                    return np.array([], dtype=np.float32)
                data = data.flat[0] if data.size == 1 else np.concatenate(data.flat)
            else:
                break
        else:
            break
    return np.array(data, dtype=np.float32).flatten()


# =========================================================
# 3. Evaluation and rendering
# =========================================================


def run_simulation(
    env_name,
    params,
    obs_mean,
    obs_std,
    hidden_size,
    num_layers,
    seeds,
    render=False,
    output_dir=None,
    prefix="",
):
    """
    Run the simulation and return the mean episode reward.
    If render=False, return only the mean reward.
    If render=True and output_dir is set, also save HTML. GIF export is disabled.
    """
    # 1. Create the environment
    try:
        env_name_clean = env_name.lower().replace(" ", "")
        env = envs.create(env_name=env_name_clean)
    except Exception as e:
        print(f"    [Error] Env '{env_name}' create failed: {e}")
        return -float("inf")

    # 2. Prepare the JAX functions
    reset_fn = jax.jit(env.reset)
    step_fn = jax.jit(env.step)

    params_jax = jnp.array(params)
    mean_jax = jnp.array(obs_mean)
    std_jax = jnp.array(obs_std)
    act_dim = env.action_size

    @jax.jit
    def policy(obs):
        return mlp_forward(
            params_jax, obs, hidden_size, act_dim, mean_jax, std_jax, num_layers
        )

    rewards = []

    # 3. Run one episode per seed
    for seed in seeds:
        rng = jax.random.PRNGKey(seed)
        state = reset_fn(rng)

        frames = []
        pipeline_states = []
        episode_reward = 0
        max_steps = 1000

        for _ in range(max_steps):
            if render:
                pipeline_states.append(state.pipeline_state)
                # Lower the resolution for faster rendering or raise it for more detail.
                # frames.append(
                #     image.render_array(
                #         env.sys, state.pipeline_state, width=400, height=300
                #     )
                # )

            action = policy(state.obs)
            state = step_fn(state, action)
            episode_reward += float(state.reward)

            if state.done:
                break

        rewards.append(episode_reward)

        # 4. Save the rendered output when rendering is enabled
        if render and output_dir:
            base_name = f"{prefix}_Seed{seed}_Rew{episode_reward:.0f}"

            # Save the GIF
            # gif_path = os.path.join(output_dir, f"{base_name}.gif")
            # imageio.mimsave(gif_path, frames, fps=50)

            # Save the HTML file
            html_path = os.path.join(output_dir, f"{base_name}.html")
            html_content = html.render(env.sys, pipeline_states)
            with open(html_path, "w") as f:
                f.write(html_content)

            print(f"    Saved: {os.path.basename(html_path)}")

    return np.mean(rewards)


# =========================================================
# 4. Main workflow
# =========================================================


def process_algorithm(algo_name):
    input_dir = os.path.join(DATA_ROOT, algo_name)
    output_dir = os.path.join(OUTPUT_ROOT, algo_name)

    dec_files = glob.glob(os.path.join(input_dir, "*_Dec_*.mat"))
    if not dec_files:
        return

    print(f"\n=== Processing Algorithm: {algo_name} ({len(dec_files)} files) ===")

    # 1. Load all trial data in advance
    loaded_trials = []
    print("  Loading .mat files...")
    for dec_path in dec_files:
        match = re.search(r"_Dec_(\d{8}_\d{6})\.mat$", dec_path)
        if not match:
            continue
        timestamp = match.group(1)

        norm_filename = os.path.basename(dec_path).replace(
            f"_Dec_{timestamp}", f"_Normalizer_{timestamp}"
        )
        norm_path = os.path.join(input_dir, norm_filename)

        if not os.path.exists(norm_path):
            continue

        try:
            dec_data = scipy.io.loadmat(dec_path)
            norm_data = scipy.io.loadmat(norm_path)
            loaded_trials.append(
                {
                    "ts": timestamp,
                    "dec": dec_data["Dec"],
                    "norm": norm_data["normalizer"],
                }
            )
        except Exception:
            continue

    if not loaded_trials:
        print("  No valid trials loaded.")
        return

    # Find the maximum task count across all loaded Dec arrays
    max_tasks = 0
    for trial in loaded_trials:
        if trial["dec"].ndim > 0:
            max_tasks = max(max_tasks, trial["dec"].shape[0])

    print(f"  Max tasks detected: {max_tasks}")

    # 2. Find the best trial for each task
    os.makedirs(output_dir, exist_ok=True)

    for t_idx in range(max_tasks):
        best_avg_reward = -float("inf")
        best_trial_info = None

        task_env_name = "unknown"  # Environment name for logging

        # --- Phase A: Evaluate all saved trials ---
        for trial in loaded_trials:
            # Read the current task's data from this trial, skipping invalid entries
            try:
                dec_matrix = trial["dec"]
                normalizers = trial["norm"]

                # Check that this trial includes the current task
                n_tasks_in_file = dec_matrix.shape[0]
                if t_idx >= n_tasks_in_file:
                    continue

                # Get the task's normalizer
                if normalizers.ndim == 2:
                    if normalizers.shape[0] == 1:
                        task_struct = normalizers[0, t_idx]
                    else:
                        task_struct = normalizers[t_idx, 0]
                else:
                    task_struct = normalizers[t_idx]

                # Extract the environment name
                raw_name = task_struct["name"]
                env_name = get_clean_env_name(raw_name)
                task_env_name = env_name  # Update the name used for logging

                # Extract the observation mean and standard deviation
                obs_mean = sanitize_numeric_array(task_struct["mean"])
                obs_std = sanitize_numeric_array(task_struct["std"])
                if obs_mean.size == 0:
                    continue

                # Read the network architecture
                try:
                    h_size = int(sanitize_item(task_struct["hiddenSize"]))
                    n_layers = int(sanitize_item(task_struct["hiddenLayers"]))
                except:
                    h_size = DEFAULT_HIDDEN_SIZE
                    n_layers = DEFAULT_NUM_LAYERS

                # Extract the policy parameters
                params = sanitize_numeric_array(dec_matrix[t_idx, :])
                params = params[~np.isnan(params)]

                # Evaluate the policy without rendering
                avg_rew = run_simulation(
                    env_name,
                    params,
                    obs_mean,
                    obs_std,
                    h_size,
                    n_layers,
                    seeds=FIXED_SEEDS,
                    render=False,
                )

                # Keep the trial with the highest mean reward
                if avg_rew > best_avg_reward:
                    best_avg_reward = avg_rew
                    best_trial_info = {
                        "ts": trial["ts"],
                        "env": env_name,
                        "params": params,
                        "mean": obs_mean,
                        "std": obs_std,
                        "h_size": h_size,
                        "n_layers": n_layers,
                    }

            except Exception as e:
                # print(f"    Warning: Error evaluating trial {trial['ts']} task {t_idx}: {e}")
                continue

        # --- Phase B: Render the best trial ---
        if best_trial_info:
            print(f"\n  > Task {t_idx + 1}: {best_trial_info['env']}")
            print(
                f"    Best Trial: {best_trial_info['ts']} | Avg Rew: {best_avg_reward:.2f}"
            )
            print("    Rendering best trial...")

            # Build the output filename prefix
            clean_env = best_trial_info["env"].replace("/", "_")
            file_prefix = f"T{t_idx + 1}_{clean_env}_BestTrial_{best_trial_info['ts']}"

            run_simulation(
                best_trial_info["env"],
                best_trial_info["params"],
                best_trial_info["mean"],
                best_trial_info["std"],
                best_trial_info["h_size"],
                best_trial_info["n_layers"],
                seeds=FIXED_SEEDS,
                render=True,
                output_dir=output_dir,
                prefix=file_prefix,
            )
        else:
            print(f"\n  > Task {t_idx + 1}: No valid trials found.")


def main():
    if not os.path.exists(DATA_ROOT):
        print(f"Data directory '{DATA_ROOT}' not found.")
        sys.exit()

    algo_folders = [
        f for f in os.listdir(DATA_ROOT) if os.path.isdir(os.path.join(DATA_ROOT, f))
    ]

    if not algo_folders:
        print(f"No algorithm folders found in {DATA_ROOT}")
        return

    for algo in algo_folders:
        process_algorithm(algo)


if __name__ == "__main__":
    main()
