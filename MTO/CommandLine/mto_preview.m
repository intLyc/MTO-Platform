function [fig, files] = mto_preview(input, view, varargin)
%MTO_PREVIEW Draw a Test module figure without launching the GUI.
%   mto_preview(CMT1(), 'Tasks Figure (1D Unified)', 'Samples', 100);
%   mto_preview(D, 'Convergence', 'Problem', 1, 'Algorithm', 2, 'Rep', 1);
%   mto_preview(D, 'Pareto Front', 'Visible', 'off', 'Save', 'test.pdf');
%
%   Task slices (1D/2D Unified or Real) and Feasible Region (2D) evaluate a
%   live Problem object. The sample grid includes both endpoints. Convergence
%   and Pareto Front take a single run from MTOData, defaulting to the first
%   problem, algorithm and repetition. Save and Visible work as in mto_plot.
%   Reference overrides use indices in the original dataset, before selection.
%
%   See also mto_plot, mto_load.

session = mto_session('path'); %#ok<NASGU>
p = inputParser;
p.PartialMatching = false;
addParameter(p, 'Samples', 100);
addParameter(p, 'Problem', 1);
addParameter(p, 'Algorithm', 1);
addParameter(p, 'Rep', 1);
addParameter(p, 'Reference', []);
addParameter(p, 'Visible', 'on');
addParameter(p, 'Save', '');
addParameter(p, 'Overwrite', false);
parse(p, varargin{:});
o = p.Results;
view = validatestring(view, {'Tasks Figure (1D Unified)', 'Tasks Figure (1D Real)', ...
    'Tasks Figure (2D Unified)', 'Tasks Figure (2D Real)', 'Feasible Region (2D)', ...
    'Convergence', 'Pareto Front'});

% Supply only the Test renderer inputs. The same functions draw to ordinary
% axes in batch mode and UI axes in App Designer.
state.TShowTypeDropDown.Value = view;
state.showError = @(exception, title) rethrow(exception);
if ismember(view, {'Convergence', 'Pareto Front'})
    ValidateMTOData(input);
    problem = mto_indices(o.Problem, {input.Problems.Name});
    algorithm = mto_indices(o.Algorithm, {input.Algorithms.Name});
    validateattributes(o.Rep, {'numeric'}, {'scalar','positive','integer','<=',input.Reps});
    if ~isscalar(problem) || ~isscalar(algorithm)
        error('MToP:PreviewSelection', 'Select a single problem and algorithm.');
    end
    if strcmp(view, 'Pareto Front') && any(input.Problems(problem).M ~= 2)
        error('MToP:PreviewPareto', 'Test Pareto Front requires two objectives per task.');
    end
    state.TData.Reps = 1;
    state.TData.Problems = input.Problems(problem);
    state.TData.Algorithms = input.Algorithms(algorithm);
    state.TData.Results = input.Results(problem, algorithm, o.Rep);
    state.TData.RunTimes = input.RunTimes(problem, algorithm, o.Rep);
    history = ReadRunMetadata(input);
    state.TData.Meta.History = history(problem, algorithm, o.Rep);
    if any(input.Problems(problem).M > 1) || ~isempty(o.Reference)
        refs = ResolveMTOReference(input,o.Reference);
        refs = refs([refs.Problem]==problem);
        [refs.Problem] = deal(1);
        state.TShowTypeDropDown.UserData = refs;
    end
else
    if ~isa(input, 'Problem') || ~isscalar(input)
        error('MToP:PreviewProblem', 'Task slices require a Problem instance.');
    end
    validateattributes(o.Samples, {'numeric'}, {'scalar','integer','positive','finite'});
    state.TProblemTree.Children.NodeData = input;
    state.TSampleNumberEditField.Value = o.Samples;
end
[fig, files] = mto_render(@(options) drawPreview(state, options.Visible), 1, o, nargout > 0);
end

function fig = drawPreview(state, visible)
fig = figure('Visible', visible);
try
    state.TUIAxes = axes(fig);
    PlotTest(state);
    set(state.TUIAxes, 'OuterPosition', [0, 0, 1, 1]);
catch ME
    delete(fig);
    rethrow(ME);
end
end
