function dimension = cec10ConstrainedDimension(dimension)
%CEC10CONSTRAINEDDIMENSION Use the nearest supported dimension, preferring 10 on ties.
if dimension ~= 10 && dimension ~= 30
    choices = [10, 30];
    [~, index] = min([abs(dimension - 10), abs(dimension - 30)]);
    dimension = choices(index);
end
end
