function average = meanTaskZScore(values)
% Standardize each task/checkpoint over all algorithms and repetitions,
% then average the standardized scores across tasks.
for t = 1:size(values, 1)
    for g = 1:size(values, 4)
        sample = values(t, :, :, g);
        center = mean(sample, 'all');
        scale = std(sample, 0, 'all');
        if scale == 0
            values(t, :, :, g) = 0;
        else
            values(t, :, :, g) = (sample - center) ./ scale;
        end
    end
end
average = mean(values, 1);
end
