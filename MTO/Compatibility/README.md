# Deprecated 1.x helper functions

These functions forward calls to the current implementations. **Support will end in a future release.** MToP 2.0 keeps the original function signatures and return order. Run `mto_setup()` from the `MTO` directory after updating an existing checkout so MATLAB can find the moved functions.

Use the [migration table](../../Doc/Migration-1x.md#shared-functions) to update custom code. MATLAB's `help` command also shows the replacement for each function. For example, `help GA_Crossover` points to `simulatedBinaryCrossover`.

This notice applies only to the files in this directory. The `mto` and `MTO_CMD` command-line interfaces, algorithm extension methods and `MTOData` archives remain supported.
