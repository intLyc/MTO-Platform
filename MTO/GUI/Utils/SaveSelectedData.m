function saved = SaveSelectedData(owner, nodes)
%SAVESELECTEDDATA Save one named file or a batch in one selected folder.
% Only successfully written nodes should lose their unsaved marker.
saved = false(size(nodes));
if isempty(nodes), return; end
batch = numel(nodes) > 1;
if batch
    folder = SelectMTOFile(owner,'folder','','Save Selected Data');
    if isequal(folder,0), return; end
else
    suggested = [nodeName(nodes.UserData.Name) '.mat'];
    [file,folder] = SelectMTOFile(owner,'save','*.mat','Save Data',suggested);
    if isequal(file,0), return; end
end

failures = {};
for i = 1:numel(nodes)
    try
        if batch
            name = nodeName(nodes(i).UserData.Name);
            file = [name '.mat'];
            number = 1;
            while isfile(fullfile(folder,file)) || isfolder(fullfile(folder,file))
                number = number + 1;
                file = sprintf('%s_%d.mat',name,number);
            end
        end
        % Only a single-file chooser can confirm replacement.
        WriteMTOData(nodes(i).NodeData,fullfile(folder,file),~batch);
        saved(i) = true;
    catch err
        failures{end+1} = sprintf('%s: %s',nodes(i).Text,err.message);
    end
end
if ~isempty(failures)
    fprintf(2,'%s\n',strjoin(failures,newline));
    message = sprintf('Saved %d of %d datasets.\n%s',nnz(saved),numel(nodes),failures{1});
    if numel(failures) > 1
        message = [message newline 'See the Command Window for all errors.'];
    end
    uialert(owner,message,'Save Data','Icon','warning','Interpreter','none');
end
end

function name = nodeName(label)
name = strtrim(char(label));
name = regexprep(name,'(?i)\.mat$','');
name = regexprep(name,'[<>:"/\\|?*\x00-\x1F]','_');
% Long split/merge labels can exceed a filesystem's component limit.
bytes = unicode2native(name,'UTF-8');
if numel(bytes) > 230
    cut = 231;
    while bitand(bytes(cut),192) == 128, cut = cut - 1; end
    name = native2unicode(bytes(1:cut-1),'UTF-8');
end
name = regexprep(name,'^[. ]+|[. ]+$','');
if isempty(name), name = 'MTOData'; end
if ~isempty(regexpi(name,'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)','once'))
    name = ['_' name];
end
end
