function [result,name,reason] = TestParetoMetric(app)
% Use the same automatic choice for the Test readout, curve and report.
refs = TestTaskReferences(app);
info = ReferenceSummary(refs);
name = info.DefaultMetric;
reason = info.Reason;
% A live plot must not advance a solver's random stream (Monte Carlo HV).
state = rng;
restore = onCleanup(@() rng(state));
result = feval(name,app.TData,false,refs);
end
