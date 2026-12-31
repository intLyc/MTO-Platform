function [names, index] = experimentHelpers(index, roots, object, file)
%EXPERIMENTHELPERS Record local sources without a solver or suite registry.
% This is conservative evidence, not a runtime trace. Include optional
% branches, private functions and literal function handles used by tasks.
names = roots;
pending = roots;
seen = struct();
owner = '';
if nargin > 2
    % Base classes already have their own checksums and dependency list.
    seen = struct('Algorithm',true,'Problem',true);
    [~,owner] = fileparts(file);
    pending{end+1} = owner;
    if isa(object,'Problem')
        handles = object.Fnc(cellfun(@(fn) isa(fn,'function_handle'),object.Fnc));
        tasks = cellfun(@func2str,handles,'UniformOutput',false);
        pending = [pending, symbols(strjoin(unique(tasks),' '),index.Files)];
    end
end
while ~isempty(pending)
    key = pending{end};
    pending(end) = [];
    if ~isfield(index.Files,key) || isfield(seen,key), continue; end
    seen.(key) = true;
    entry = index.Files.(key);
    if ischar(entry)
        % Replace each path with its outgoing references on first use.
        [entry,index] = dependencies(entry,key,owner,index);
        index.Files.(key) = entry;
    end
    if ~strcmp(key,owner), names{end+1} = key; end %#ok<AGROW>
    pending = [pending,entry]; %#ok<AGROW>
end
names = setdiff(names,{'Algorithm','Problem'});
end

function [names,index] = dependencies(file,key,owner,index)
% A private folder belongs to its parent. Do not pull an unrelated
% plotting or export subsystem into every run that uses a layout helper.
[names,words] = references(file,index.Files);
folder = fullfile(fileparts(file),'private');
if ~isfolder(folder), return; end
group = find(strcmp({index.Private.Folder},folder),1);
if ~isempty(group)
    scope = index.Private(group);
    if strcmp(key,owner) || any(ismember(scope.Names,words))
        names = [setdiff(names,scope.Names),scope.References];
    end
    return;
end
files = dir(fullfile(folder,'*.m'));
files = files(~[files.isdir]);
if isempty(files), return; end
local = erase({files.name},'.m');
if ~strcmp(key,owner)
    if ~any(ismember(local,words)), return; end
    % Direct private files stay in the class's Helpers. Shared dependencies
    % keep their own scope, even if a solver has a file of the same name.
    index.PrivateSHA256.(key) = experimentSourceDigests({},[],file);
end
% Include conditional branches within an active private folder once.
refs = cell(1,numel(files));
for i = 1:numel(files)
    refs{i} = references(fullfile(folder,files(i).name),index.Files);
end
refs = reshape(setdiff([refs{:}],local),1,[]);
index.Private(end+1) = struct('Folder',folder,'Names',{local},'References',{refs});
names = [setdiff(names,local),refs];
end

function [names,words] = references(file,index)
% Use only text from installed .m files. Never evaluate a recorded callback.
text = fileread(file);
% Drop comment lines and literal labels such as 'GA/DE'. Keep bare
% identifiers, including callbacks and constructors passed as arguments.
text = regexprep(text, '(?m)^[ \t]*%[^\r\n]*', '');
text = regexprep(text, '(?<![\w.)\]}])''(?:[^''\r\n]|'''')*''|"[^"\r\n]*"', '');
[names,words] = symbols(text,index);
end

function [names,words] = symbols(text,index)
words = regexp(text,'(?<![\w.])[A-Za-z]\w*','match');
names = unique(words(isfield(index,words)));
end
