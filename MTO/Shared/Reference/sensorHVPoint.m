function [point, lower] = sensorHVPoint(suite, n)
%SENSORHVPOINT Keep historical sensor boxes unless positive HV is impossible.
% On the distributed grid one sensor covers at most 124 of 2500 points,
% and the fraction covered is at most sum(r.^2). See Doc/References.md.
lower = [100 * max(0, 1 - 124*n/2500), 1.1*n];
coverageCost = 0;
if strcmpi(suite,'MOSCP2')
    % Cost includes 10 * (1 - covered fraction).
    coverageCost = 10;
    lower(2) = max(lower(2), n + coverageCost);
end
point = [80 40];
if any(lower >= point)
    % Coverage loss is at most 100. Each radius is at most 0.25.
    upperCost = 1.625*n + coverageCost;
    point = [110, max(70, floor(upperCost) + 1)];
end
end
