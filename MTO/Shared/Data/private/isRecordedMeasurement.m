function valid = isRecordedMeasurement(entry)
%ISRECORDEDMEASUREMENT Preserve historical observations unless relative.
% LegacyMetricResult knows the built-in dependencies, including incorrect
% old flags. Keep an unmarked custom table without adding a flag to the file.
valid = isscalar(entry) && IsMetricResult(entry.Result);
if ~valid, return; end
view = LegacyMetricResult(entry.Result,entry.Name);
valid = ~isfield(view,'IsRelative') || isequal(view.IsRelative,false);
end
