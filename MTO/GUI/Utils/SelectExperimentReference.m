function changed = SelectExperimentReference(app,previous)
% Use existing Experiment controls. Cancelling or rejecting an input keeps
% both the current table and the previous analysis configuration intact.
control = app.EDataTypeDropDown;
command = control.Value;
control.Value = previous;
changed = false;
switch command
    case 'Load reference...'
        [file,folder] = SelectMTOFile(app.MToPUIFigure,'open','*.json','Select task references');
        if isequal(file,0), return; end
        override = jsondecode(fileread(fullfile(folder,file),'Encoding','UTF-8'));
        if isempty(override), error('MToP:InvalidReference','Empty reference file.'); end
    case 'Set HV point...'
        n = app.EData.Problems(1).M(1);
        prompt = sprintf('One JSON array with %d coordinates for all tasks',n);
        answer = inputdlg(prompt,'Fixed HV point',1);
        if isempty(answer), return; end
        point = jsondecode(answer{1});
        if isempty(point), error('MToP:InvalidReference','Enter a nonempty HV point.'); end
        refs = ResolveMTOReference(app.EData,control.UserData);
        override = ApplyMTOReference(refs,struct('HVPoint',point,'Source','GUI'));
        CheckMetricReference('HV_RefPoint',override);
    case 'Clear reference'
        override = [];
end
SetExperimentMetricMenu(app,override,previous);
changed = true;
end
