function index = selectSourceTask(weights)
%SELECTSOURCETASK Sample a task from the legacy roulette wheel.
% Retain the scalar accumulation order and the closed upper boundary.
n = length(weights);
total = 0;
for i = 1:n
    total = total + weights(i);
end
cumulative = ones(1,n);
for i = 1:n
    if i == 1
        cumulative(i) = weights(i) / total;
    else
        cumulative(i) = cumulative(i-1) + weights(i) / total;
    end
end
draw = rand;
for i = 1:n
    if (i == 1 || draw > cumulative(i-1)) && draw <= cumulative(i)
        index = i;
    end
end
end
