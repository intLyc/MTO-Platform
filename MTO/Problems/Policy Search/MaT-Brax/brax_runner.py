import os

# ---------------------------------------------------------
# 1. JAX Configuration for CPU Usage
# ---------------------------------------------------------
os.environ.setdefault(
    "XLA_FLAGS", f"--xla_force_host_platform_device_count={os.cpu_count() or 1}"
)

import jax
import jax.numpy as jnp
import numpy as np
from brax import envs

try:
    devices = jax.devices()
    n_devices = len(devices)

    if n_devices > 0:
        backend = devices[0].platform
    else:
        backend = "unknown"

    print(f"---------------------------------------------------------")
    print(f"Running on Backend: {backend.upper()}")
    print(f"Total Devices Detected: {n_devices}")
    print(f"Device List: {devices}")

    if backend == "cpu" and n_devices > 1:
        print(f"Mode: CPU Multi-Core Parallelism (Active on {n_devices} cores)")
    elif backend == "gpu":
        print(f"Mode: GPU Acceleration (Active on {n_devices} GPU(s))")
    print(f"---------------------------------------------------------")

except Exception as e:
    print(f"Warning: Could not detect JAX devices. Error: {e}")

# ---------------------------------------------------------
# 2. Caching & Environment Management
# ---------------------------------------------------------
ENV_LIST = [
    "inverted_pendulum",
    "inverted_double_pendulum",
    "reacher",
    "pusher",
    "swimmer",
    "halfcheetah",
    "hopper",
    "walker2d",
    "ant",
    "humanoid",
]
ENV_CACHE = {}
JIT_CACHE = {}


def get_or_create_env(env_name):
    if env_name not in ENV_CACHE:
        ENV_CACHE[env_name] = envs.create(env_name=env_name, auto_reset=True)
    return ENV_CACHE[env_name]


def get_env_info(env_idx):
    env_name = ENV_LIST[int(env_idx)]
    env = get_or_create_env(env_name)
    # Return large number for max steps (handled in make_eval_function)
    return float(env.observation_size), float(env.action_size), 1000.0


# ---------------------------------------------------------
# 3. Welford Online Update (JAX Version)
# ---------------------------------------------------------
def welford_update_jax(carry_stats, new_batch_obs, valid_rollouts):
    """
    Updates Welford statistics with a new batch of observations.
    carry_stats: tuple (count, mean, m2) accumulated stats so far
    new_batch_obs: array (batch_size, obs_dim) observations at current step
    valid_rollouts: boolean mask excluding padding added for parallel evaluation
    """
    n_a, mean_a, m2_a = carry_stats

    # Calculate stats for the new batch (Set B)
    n_b = jnp.sum(valid_rollouts)
    mask = valid_rollouts[:, None]
    mean_b = jnp.sum(new_batch_obs, axis=0, where=mask) / jnp.maximum(n_b, 1)
    m2_b = jnp.sum((new_batch_obs - mean_b) ** 2, axis=0, where=mask)

    # Merge stats (Set A + Set B)
    n_new = n_a + n_b
    n_new_safe = jnp.maximum(n_new, 1e-6)  # Avoid division by zero

    delta = mean_b - mean_a

    # Update Mean
    mean_new = mean_a + delta * (n_b / n_new_safe)

    # Update M2
    # Formula: M2_new = M2_a + M2_b + delta^2 * (n_a * n_b / n_new)
    m2_new = m2_a + m2_b + (delta**2) * (n_a * n_b / n_new_safe)

    return (n_new, mean_new, m2_new)


# ---------------------------------------------------------
# 4. Neural Network (Forward Pass)
# ---------------------------------------------------------
def mlp_forward(params, obs, hidden_size, act_dim, obs_mean, obs_std, num_layers):
    # 1. Observation Normalization
    # Note: obs_std from MATLAB likely includes epsilon, but adding 1e-6 here is safe
    norm_obs = (obs - obs_mean) / (obs_std + 1e-6)
    norm_obs = jnp.clip(norm_obs, -5.0, 5.0)

    # 2. Parameter Unpacking
    idx = 0
    # (A) Unpack b1
    b1 = params[idx : idx + hidden_size]
    idx += hidden_size

    # (B) Unpack Middle Layers
    middle_layers = []
    for _ in range(num_layers - 1):
        w_size = hidden_size * hidden_size
        w = params[idx : idx + w_size].reshape(hidden_size, hidden_size)
        idx += w_size
        b_size = hidden_size
        b = params[idx : idx + b_size]
        idx += b_size
        middle_layers.append((w, b))

    # (C) Unpack Output Layer
    w_out_size = hidden_size * act_dim
    w_out = params[idx : idx + w_out_size].reshape(hidden_size, act_dim)
    idx += w_out_size
    b_out_size = act_dim
    b_out = params[idx : idx + b_out_size]
    idx += b_out_size

    # (D) Unpack W1 (Input -> Hidden)
    obs_dim = obs.shape[-1]
    w1_size = obs_dim * hidden_size
    w1 = params[idx : idx + w1_size].reshape(obs_dim, hidden_size)

    # 3. Computation Graph
    x = jnp.tanh(jnp.dot(norm_obs, w1) + b1)
    for w, b in middle_layers:
        x = jnp.tanh(jnp.dot(x, w) + b)
    logits = jnp.dot(x, w_out) + b_out

    return jnp.tanh(logits)


# ---------------------------------------------------------
# 5. Computation Graph Construction (Fixed for ES)
# ---------------------------------------------------------
def make_eval_function(env, hidden_size, max_steps, num_layers, use_pmap=False):
    act_dim = env.action_size
    obs_dim = env.observation_size

    def step_batch_fn(carry, valid_rollouts):
        (
            current_states,
            current_cum_rewards,
            batch_params,
            obs_mean,
            obs_std,
            run_count,
            run_mean,
            run_m2,
            done_mask,
        ) = carry

        batch_actions = jax.vmap(
            mlp_forward, in_axes=(0, 0, None, None, None, None, None)
        )(
            batch_params,
            current_states.obs,
            hidden_size,
            act_dim,
            obs_mean,
            obs_std,
            num_layers,
        )

        next_states = jax.vmap(env.step)(current_states, batch_actions)

        valid_reward = next_states.reward * done_mask
        new_cum_rewards = current_cum_rewards + valid_reward

        is_done = jnp.where(next_states.done > 0.5, 1.0, 0.0)
        new_done_mask = done_mask * (1.0 - is_done)

        # Keep observations after auto-reset so each real rollout has equal weight.
        new_stats = welford_update_jax(
            (run_count, run_mean, run_m2), current_states.obs, valid_rollouts
        )
        (new_count, new_mean, new_m2) = new_stats

        new_carry = (
            next_states,
            new_cum_rewards,
            batch_params,
            obs_mean,
            obs_std,
            new_count,
            new_mean,
            new_m2,
            new_done_mask,
        )
        return new_carry, None

    def eval_chunk(rng_batch, chunk_params, obs_mean, obs_std, valid_rollouts):
        count = chunk_params.shape[0]
        init_states = jax.vmap(env.reset)(rng_batch)
        init_rewards = jnp.zeros(count)

        init_done_mask = jnp.ones(count)

        # Initialize accumulation stats
        init_run_count = 0.0
        init_run_mean = jnp.zeros(obs_dim)
        init_run_m2 = jnp.zeros(obs_dim)

        init_carry = (
            init_states,
            init_rewards,
            chunk_params,
            obs_mean,
            obs_std,
            init_run_count,
            init_run_mean,
            init_run_m2,
            init_done_mask,
        )

        # Scan loop
        (final_states, final_rewards, _, _, _, final_n, final_mu, final_m2, _), _ = (
            jax.lax.scan(
                lambda carry, _: step_batch_fn(carry, valid_rollouts),
                init_carry, None, length=int(max_steps), unroll=10
            )
        )

        return final_rewards, (final_n, final_mu, final_m2)

    if use_pmap:
        return jax.pmap(eval_chunk, in_axes=(0, 0, None, None, 0))
    else:
        return jax.jit(eval_chunk)


# ---------------------------------------------------------
# 6. Execution Interface (Called by MATLAB)
# ---------------------------------------------------------
def run_episode(
    env_idx,
    params_np,
    hidden_size,
    num_rollouts,
    obs_mean,
    obs_std,
    num_layers=2,
    seed=42,
):
    env_idx = int(env_idx)
    hidden_size = int(hidden_size)
    num_layers = int(num_layers)
    env_name = ENV_LIST[env_idx]

    obs_mean_jax = jnp.array(obs_mean)
    obs_std_jax = jnp.array(obs_std)

    # 1. Prepare Data
    pop_size = params_np.shape[0]
    # Repeat parameters for stochastic rollouts (average later)
    if num_rollouts > 1:
        params_flat = np.repeat(params_np, num_rollouts, axis=0)
    else:
        params_flat = params_np

    total_needed = params_flat.shape[0]
    n_devices = jax.local_device_count()
    use_pmap = n_devices > 1

    # 2. Padding logic for multi-device PMAP
    if use_pmap:
        remainder = total_needed % n_devices
        if remainder != 0:
            pad_len = n_devices - remainder
            # Pad with the first individual to fill the batch
            padding = np.tile(params_flat[0], (pad_len, 1))
            params_padded = np.concatenate([params_flat, padding], axis=0)
        else:
            pad_len = 0
            params_padded = params_flat

        batch_per_device = params_padded.shape[0] // n_devices
        params_jax = jnp.array(params_padded.reshape(n_devices, batch_per_device, -1))
        compile_batch_dim = batch_per_device
    else:
        pad_len = 0
        params_jax = jnp.array(params_flat)
        compile_batch_dim = total_needed

    # 3. Compile / Retrieve from Cache
    # Cache key includes batch_dim to trigger recompile if pop_size changes
    cache_key = (env_name, hidden_size, compile_batch_dim, use_pmap, num_layers)
    if cache_key not in JIT_CACHE:
        env = get_or_create_env(env_name)
        # Assuming fixed 1000 steps for Brax benchmarks
        eval_func = make_eval_function(
            env, hidden_size, 1000, num_layers, use_pmap=use_pmap
        )
        JIT_CACHE[cache_key] = eval_func

    # 4. Execute
    # Assign reset keys in rollout order before padding or sharding. Moving a
    # policy to a different device must not change its initial state.
    rng_input = jax.random.split(jax.random.PRNGKey(int(seed)), total_needed)
    if use_pmap:
        if pad_len:
            rng_input = jnp.pad(rng_input, ((0, pad_len), (0, 0)), mode="edge")
        rng_input = rng_input.reshape(n_devices, batch_per_device, -1)

    # Batches with different amounts of padding can share the same compiled shape.
    valid_rollouts = np.arange(total_needed + pad_len) < total_needed
    valid_rollouts = valid_rollouts.reshape(params_jax.shape[:-1])
    raw_scores, raw_stats = JIT_CACHE[cache_key](
        rng_input, params_jax, obs_mean_jax, obs_std_jax, valid_rollouts
    )

    # 5. Process Scores
    raw_scores = np.array(raw_scores).flatten()
    if pad_len > 0:
        raw_scores = raw_scores[:-pad_len]

    # Reshape to (pop_size, num_rollouts) and average
    final_scores = np.mean(raw_scores.reshape(pop_size, num_rollouts), axis=1)

    # 6. Aggregate Statistics (Welford Merge)
    if use_pmap:
        # raw_stats is a tuple of arrays: (counts, means, m2s) across devices
        n_list = np.array(raw_stats[0])
        mu_list = np.array(raw_stats[1])
        m2_list = np.array(raw_stats[2])

        # Start with stats from device 0
        total_n = n_list[0]
        total_mu = mu_list[0]
        total_m2 = m2_list[0]

        # Merge stats from other devices
        for i in range(1, n_devices):
            n_b = n_list[i]
            if n_b == 0:
                continue
            mu_b = mu_list[i]
            m2_b = m2_list[i]

            n_new = total_n + n_b
            delta = mu_b - total_mu

            # Welford Merge Formula
            new_mu = total_mu + delta * (n_b / n_new)
            new_m2 = total_m2 + m2_b + (delta**2) * (total_n * n_b / n_new)

            total_n = n_new
            total_mu = new_mu
            total_m2 = new_m2

        final_n = total_n
        final_mu = total_mu
        final_m2 = total_m2
    else:
        # Single device, no merge needed
        final_n = np.array(raw_stats[0])
        final_mu = np.array(raw_stats[1])
        final_m2 = np.array(raw_stats[2])

    # Return compatible types for MATLAB
    return [final_scores.tolist(), float(final_n), final_mu.tolist(), final_m2.tolist()]
