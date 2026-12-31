function [result, data, cached] = mto_metric(data, names, options)
%MTO_METRIC Resolve one or more Experiment metrics on a complete dataset.
%   [R,D] = mto_metric(D, 'Obj');
%   [results,D,hits] = mto_metric(D, {'IGD','HV'}, 'Parallel', true);
%   R = mto_metric(D, 'Reps');
%
%   A single name returns the metric result plus its internal Name. A cell
%   or string array of names returns a cell array in the same order. Save
%   the second output to keep the GUI-compatible Metrics cache. The third
%   output identifies cache hits. Reps is a display option and is not cached.
%   UseCache=false ignores saved metrics and leaves the input cache intact.
%   ForceRecompute=true refreshes requested entries. Both modes start with
%   an empty working cache so derived metrics cannot read stale base values.
%   A v2 batch evaluates requested bases first and preserves output order.
%   Refreshing a base invalidates dependent tables and partial measurements.
%   Reference is a per-analysis override. It bypasses stored scores and
%   leaves the returned dataset unchanged. See mto_reference.

arguments
    data
    names
    options.Parallel (1,1) logical = false
    options.UseCache (1,1) logical = true
    options.ForceRecompute (1,1) logical = false
    options.Verbose (1,1) logical = false
    options.Reference = []
end
session = mto_session('path'); %#ok<NASGU>
ValidateMTOData(data);
[result, data, cached] = ComputeExperimentMetrics(data, names, options);
end
