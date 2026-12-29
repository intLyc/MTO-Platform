function R = mto_result(values, options)
%MTO_RESULT Adapt external row-by-algorithm-by-repetition data for tables.
%   R = mto_result(A,'Problems',{'p1','p2'},'Algorithms',{'a','b'});
%   Pass R to mto_table, mto_stats or mto_export. No histories are invented.
arguments
    values {mustBeNumeric,mustBeReal,mustBeNonempty}
    options.Problems = {}
    options.Algorithms = {}
    options.Direction {mustBeMember(options.Direction,{'Min','Max'})} = 'Min'
    options.Name {mustBeTextScalar} = 'External'
end
if ndims(values)>3, error('MToP:MetricShape','Use rows x algorithms x repetitions.'); end
R.Metric = char(options.Direction);
R.IsRelative = false;
R.RowName = labels(options.Problems,size(values,1),'Problem');
R.ColumnName = labels(options.Algorithms,size(values,2),'Algorithm');
R.TableData = double(values);
R.Name = char(options.Name);
end

function result = labels(names, count, prefix)
if isempty(names), names = compose([prefix '%d'],1:count); end
result = reshape(cellstr(names),1,[]);
if numel(result) ~= count || numel(unique(result)) ~= count || any(cellfun(@isempty,result))
    error('MToP:MetricLabels','Specify %d unique %s labels.',count,prefix);
end
end
