function refs = TestTaskReferences(app)
% Test and mto_preview keep any live overrides outside the recorded data.
refs = [];
control = app.TShowTypeDropDown;
if isobject(control) || isfield(control,'UserData')
    refs = control.UserData;
end
if isempty(refs), refs = ResolveMTOReference(app.TData); end
end
