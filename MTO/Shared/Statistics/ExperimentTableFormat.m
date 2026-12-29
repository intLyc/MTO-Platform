function format = ExperimentTableFormat(show)
%EXPERIMENTTABLEFORMAT Default display precision in the Experiment module.
switch show
    case 'Mean&Std'
        format = '%.4e (%.2e)';
    case 'Std'
        format = '%.2e';
    case {'Mean', 'Median', 'Best', 'Worst'}
        format = '%.4e';
    otherwise
        error('MToP:TableShow', 'Unknown table view "%s".', show);
end
end
