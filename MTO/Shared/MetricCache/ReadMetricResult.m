function result = ReadMetricResult(data, name, varargin)
% Reuse the first cached base metric, or calculate it through its public entry.
refs = [];
if ~isempty(ReferenceRequirement(name))
    if numel(varargin) > 1 && ~isempty(varargin{2})
        refs = varargin{2};
    else
        refs = ResolveMTOReference(data);
    end
end
result = FindMetricCache(data,name,refs);
% Task aggregates need the full base history. A 1.x score-only table is
% still valid for display. Rebuild a private base for the calculation.
if isempty(result) || ~isfield(result,'ConvergeData') || ...
        ~isstruct(result.ConvergeData) || ~isscalar(result.ConvergeData) || ...
        ~all(isfield(result.ConvergeData,{'X','Y'})) || ...
        isempty(result.ConvergeData.Y) || ...
        ~isequal(size(result.ConvergeData.X),size(result.ConvergeData.Y))
    result = feval(name, data, varargin{:});
end
end
