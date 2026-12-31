# Deprecated helper functions

**Support will end in a future release.** MToP 2.0 keeps the original function signatures and return order. Run `mto_setup()` from the `MTO` directory after updating an existing checkout so MATLAB can find the moved functions.

Most entries forward calls to the current implementations. Use the [migration table](../../Doc/Migration-1x.md#shared-functions) to update custom code. For example, `help GA_Crossover` points to `simulatedBinaryCrossover`.

The legacy dropout utilities `Estimate` and `inimodel` and the parallel timing class `Par` retain their original implementations for older scripts. Current solvers and the experiment runner do not call them.

For code that calls `MetricDependency(name)`, use `spec = MetricDefinition(name)` and read `spec.Base`. The optional second output of `MetricDefinition` lists the full dependency chain.

This notice applies only to the files in this directory. The `mto` and `MTO_CMD` command-line interfaces, algorithm extension methods and `MTOData` archives remain supported.
