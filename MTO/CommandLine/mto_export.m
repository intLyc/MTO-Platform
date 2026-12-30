function path = mto_export(input, file, options)
%MTO_EXPORT Write an Experiment table or IOHanalyzer convergence data.
%   path = mto_export(T, 'Results/Comparison.tex');
%   path = mto_export(T, 'Results/Comparison.xlsx', 'Overwrite', true);
%   path = mto_export(R, 'Results/IOH.csv', 'Type', 'IOHanalyzer', 'Data', D);
%
%   Pass mto_table output for .csv, .xlsx and .tex tables. IOHanalyzer
%   requires a metric result with convergence history and its source data.
%   The return value is the absolute file path.

arguments
    input
    file {mustBeTextScalar}
    options.Type {mustBeTextScalar, mustBeMember(options.Type, {'Table', 'IOHanalyzer'})} = 'Table'
    options.Data = []
    options.Overwrite (1,1) logical = false
end
session = mto_session('path'); %#ok<NASGU>
[~, ~, ext] = fileparts(char(file));
if strcmp(options.Type, 'IOHanalyzer')
    if ~strcmpi(ext, '.csv')
        error('MToP:ExportType', 'IOHanalyzer output requires a .csv file.');
    end
    if ~isstruct(input) || ~isscalar(input) || ~isfield(input, 'ConvergeData') || ...
            ~all(isfield(input.ConvergeData, {'X','Y'})) || isempty(input.ConvergeData.X)
        error('MToP:MissingConvergence', 'IOHanalyzer requires a metric result with convergence data.');
    end
    if ~isstruct(options.Data) || ~isscalar(options.Data) || ~isfield(options.Data, 'Problems')
        error('MToP:MissingData', 'Provide the original experiment as Data for IOHanalyzer.');
    end
    path = mto_output_path(file, options.Overwrite);
    writetable(IOHconvert(input, options.Data.Problems), path);
else
    if ~ismember(lower(ext), {'.csv', '.xlsx', '.tex'})
        error('MToP:ExportType', 'Specify a .tex, .xlsx or .csv output file.');
    end
    if ~isstruct(input) || ~isscalar(input) || ...
            ~all(isfield(input, {'DisplayData','RowName','ColumnName','Highlight','HighlightType'}))
        error('MToP:MissingTable', 'Pass the table returned by mto_table.');
    end
    path = mto_output_path(file, options.Overwrite);
    replaceSheet = options.Overwrite && strcmpi(ext,'.xlsx') && isfile(path);
    WriteExperimentTable(path, input.DisplayData, input.RowName, input.ColumnName, ...
        input.Highlight, input.HighlightType, strcmpi(ext, '.tex'), replaceSheet);
end
end
