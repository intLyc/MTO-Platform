function [dimension, budget] = cec22DimensionSettings(requested)
%CEC22DIMENSIONSETTINGS Use the suite's threshold, not nearest rounding.
if requested < 20
    dimension = 10;
    budget = 200 * 1000;
else
    dimension = 20;
    budget = 1000 * 1000;
end
end
