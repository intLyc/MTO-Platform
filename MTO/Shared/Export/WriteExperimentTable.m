function WriteExperimentTable(file, cells, rowNames, columnNames, best, highlight, isTex, replaceSheet)
%WRITEEXPERIMENTTABLE Write the Experiment module's already formatted cells.
% CSV and Excel share a blank corner and headers. Only LaTeX includes best cells.
rows = rowNames(1:size(cells, 1));
columns = columnNames(1:size(cells, 2));
if ~isTex
    tableCells = [[{''}; rows(:)], [columns(:).'; cells]];
    if nargin >= 8 && replaceSheet
        % An explicit CLI overwrite must also clear cells beyond a smaller table.
        writecell(tableCells, file, 'WriteMode', 'overwritesheet');
    else
        writecell(tableCells, file);
    end
    return;
end
input.data = cells;
if strcmp(highlight, 'None'), best = zeros(size(cells)); end
input.hl = best;
input.tableColLabels = columns(:).';
input.tableRowLabels = rows(:).';
input.tableColumnAlignment = 'c';
input.tableBorders = 0;
input.dataNanString = '-';
input.booktabs = 1;
latex = latexTable(input);
[fid, message] = fopen(file, 'w');
if fid < 0, error('MToP:WriteTable', 'Cannot open %s. %s', file, message); end
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
for i = 1:numel(latex)
    fprintf(fid, '%s\n', latex{i});
end
end
