function [figs, files] = mto_plot(R, kind, varargin)
%MTO_PLOT Draw Experiment plots from one full mto_metric result.
%   figs = mto_plot(R, 'Convergence', 'Rows', 1:2, 'Mode', 'Log Range');
%   [figs, files] = mto_plot(R, 'Pareto', 'Algorithms', {'NSGA-II','MO-MFEA'}, ...
%       'Visible', 'off', 'Save', {'front.pdf','front.png'});
%
%   Rows and Algorithms select metric rows and columns by index or name.
%   Alternatively, Cells accepts [row,column] pairs in GUI selection order.
%   Mode is Log (default), Log Type2, Log Range, Normal or Norm Range.
%   Split draws one figure per selected row in table order. Multiple figures
%   use a -rowN filename suffix. Save accepts PNG, PDF, EPS and FIG paths.
%   Existing files require Overwrite=true. Hidden figures are deleted when
%   no outputs are requested. Otherwise the caller owns the figure handles.
%   For direct metric results (e.g. IGD(D)), specify 'Metric','IGD'.
%
%   See also mto_metric, mto_preview, mto_table.

session = mto_session('path'); %#ok<NASGU>
p = inputParser;
p.PartialMatching = false;
addParameter(p, 'Rows', []);
addParameter(p, 'Algorithms', []);
addParameter(p, 'Cells', []);
addParameter(p, 'Mode', 'Log');
addParameter(p, 'Split', false);
addParameter(p, 'Metric', '');
addParameter(p, 'Visible', 'on');
addParameter(p, 'Save', '');
addParameter(p, 'Overwrite', false);
parse(p, varargin{:});
o = p.Results;
validateattributes(o.Split, {'logical','numeric'}, {'scalar','binary'});
if ~isstruct(R) || ~isscalar(R) || ~all(isfield(R, {'TableData','RowName','ColumnName'})) || isempty(R.TableData)
    error('MToP:PlotResult', 'Specify one nonempty metric result from mto_metric.');
end
if strlength(o.Metric) > 0, R.Name = char(o.Metric); end
if strcmpi(kind, 'Convergence')
    if ~isfield(R, 'ConvergeData') || isempty(R.ConvergeData) || isempty(R.ConvergeData.X)
        error('MToP:NoConvergence', 'This metric has no convergence history.');
    end
    if ~isfield(R, 'Name') || isempty(R.Name)
        error('MToP:MetricName', 'Specify Metric for a result without a metric name.');
    end
    o.Mode = validatestring(o.Mode, {'Log','Log Type2','Log Range','Normal','Norm Range'});
    draw = @PlotExperimentConvergence;
elseif strcmpi(kind, 'Pareto')
    if ~isfield(R, 'ParetoData') || isempty(R.ParetoData) || isempty(R.ParetoData.Obj)
        error('MToP:NoPareto', 'This metric has no Pareto populations.');
    end
    draw = @PlotExperimentParetoFront;
else
    error('MToP:PlotKind', 'Choose Convergence or Pareto.');
end

if isempty(o.Cells)
    rows = mto_indices(o.Rows, R.RowName);
    algorithms = mto_indices(o.Algorithms, R.ColumnName);
    [row, col] = meshgrid(rows, algorithms);
    o.Cells = [row(:), col(:)];
else
    if ~isempty(o.Rows) || ~isempty(o.Algorithms)
        error('MToP:PlotSelection', 'Specify Cells alone or use Rows and Algorithms.');
    end
    validateattributes(o.Cells, {'numeric'}, {'2d','ncols',2,'integer','positive','finite'});
    if any(o.Cells(:,1) > size(R.TableData,1) | o.Cells(:,2) > size(R.TableData,2))
        error('MToP:PlotSelection', 'Selected cells must be within the metric data.');
    end
end
rows = unique(o.Cells(:,1));
if ~o.Split, rows = rows(1); end
[figs, files] = mto_render(@(options) draw(R, options), rows, o, nargout > 0);
end
