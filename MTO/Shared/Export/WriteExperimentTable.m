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
input.tableColLabels = escapeLabels(columns);
input.tableRowLabels = escapeLabels(rows);
input.tableColumnAlignment = 'c';
input.tableBorders = 0;
input.dataNanString = '-';
input.booktabs = 1;
latex = latexTable(input);
[fid, message] = fopen(file, 'w');
if fid < 0, error('MToP:WriteTable', 'Cannot open %s. %s', file, message); end
cleanup = onCleanup(@() fclose(fid));
for i = 1:numel(latex)
    fprintf(fid, '%s\n', latex{i});
end
end

function labels = escapeLabels(names)
% Problem and solver names are plain text. Leave formatted scores unchanged.
labels = reshape(cellstr(names),1,[]);
special = '\{}_&%#$^~';
escaped = {'\textbackslash{}','\{','\}','\_','\&','\%','\#','\$','\textasciicircum{}','\textasciitilde{}'};
for i = 1:numel(labels)
    label = regexprep(labels{i},'[\r\n]+',' ');
    [mask,index] = ismember(label,special);
    if any(mask)
        chars = num2cell(label);
        chars(mask) = escaped(index(mask));
        label = [chars{:}];
    end
    labels{i} = label;
end
end
