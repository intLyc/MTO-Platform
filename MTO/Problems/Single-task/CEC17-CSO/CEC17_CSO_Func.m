function [Obj, Con] = CEC17_CSO_Func(x, I_fno, o, M)

% CEC2017 Constrained Optimization Test Suite
% Guohua Wu (email: guohuawu@nudt.edu.cn, National University of Defense Technology)

% Inputs are rows in the problem's original decision space.
% C05 rotates its two constraints independently. Other rotations use M.
[ps, D] = size(x);
if I_fno == 5
    if size(M{1}, 1) > D
        M = {M{1}(1:D, 1:D), M{2}(1:D, 1:D)};
    end
elseif size(M, 1) > D
    M = M(1:D, 1:D);
end

o = o(1:D);
y = x - repmat(o, ps, 1);
if I_fno <= 11
    [f, g, h] = evaluateShifted(y, I_fno, M);
else
    % C21-C28 reuse C12-C19 after rotating all decision variables.
    if I_fno >= 21 && I_fno <= 28
        y = (M * y')';
    end
    [f, g, h] = evaluateTransformed(y, I_fno);
end

% Report nonnegative violations in inequality, equality order.
Obj = f;
g(g < 0) = 0;
h = abs(h) - 1e-4;
h(h < 0) = 0;
Con = [g, h];
Con(isnan(Con)) = Inf;
end

function [f, g, h] = evaluateShifted(y, index, M)
[ps, D] = size(y);
switch index
    case {1, 2, 3}
        z = y;
        if index == 2
            z = (M * y')';
        end
        f = sumSquaredPrefixes(y);
        g = sum(z.^2 - 5000 .* cos(0.1 .* pi .* z) - 4000, 2);
        if index == 3
            h = -sum(y .* sin(0.1 * pi * y), 2);
        else
            h = zeros(ps, 1);
        end
    case 4
        f = sum(y.^2 - 10 .* cos(2 .* pi .* y) + 10, 2);
        g1 = sum(-y .* sin(2 * y), 2);
        g2 = sum(y .* sin(y), 2);
        g = [g1, g2];
        h = zeros(ps, 1);
    case 5
        M1 = M{1};
        M2 = M{2};
        z1 = (M1 * y')';
        z2 = (M2 * y')';
        f = sum(100 * (y(:, 1:D - 1).^2 - y(:, 2:D)).^2 + (y(:, 1:D - 1) - 1).^2, 2);
        g1 = sum(z1.^2 - 50 .* cos(2 .* pi .* z1) - 40, 2);
        g2 = sum(z2.^2 - 50 .* cos(2 .* pi .* z2) - 40, 2);
        g = [g1, g2];
        h = zeros(ps, 1);
    case 6
        f = sum(y.^2 - 10 .* cos(2 .* pi .* y) + 10, 2);
        h1 = sum(-y .* sin(y), 2);
        h2 = sum(y .* sin(pi * y), 2);
        h3 = sum(-y .* cos(y), 2);
        h4 = sum(y .* cos(pi * y), 2);
        h5 = sum(y .* sin(2 * sqrt(abs(y))), 2);
        h6 = sum(-y .* sin(2 * sqrt(abs(y))), 2);
        h = [h1, h2, h3, h4, h5, h6];
        g = zeros(ps, 1);
    case 7
        f = sum(y .* sin(y), 2);
        h1 = sum(y - 100 * cos(0.5 * y) + 100, 2);
        h2 = sum(-y + 100 * cos(0.5 * y) - 100, 2);
        h = [h1, h2];
        g = zeros(ps, 1);
    case 8
        f = max(y, [], 2);
        z1 = y(:, 1:2:D);
        z2 = y(:, 2:2:D);
        % Only complete odd/even pairs enter the equality constraints.
        h1 = zeros(ps, 1, 'like', y);
        h2 = h1;
        for i = 1:floor(D / 2)
            h1 = h1 + sum(z1(:, 1:i), 2).^2;
            h2 = h2 + sum(z2(:, 1:i), 2).^2;
        end
        h = [h1, h2];
        g = zeros(ps, 1);
    case 9
        f = max(y, [], 2);
        z1 = y(:, 1:2:D);
        z2 = y(:, 2:2:D);
        h = sum((z1(:, 1:round(D / 2) - 1).^2 - z1(:, 2:round(D / 2))).^2, 2);
        g = prod(z2, 2);
    case 10
        f = max(y, [], 2);
        h1 = sumSquaredPrefixes(y);
        h2 = sum((y(:, 1:D - 1) - y(:, 2:D)).^2, 2);
        h = [h1, h2];
        g = zeros(ps, 1);
    case 11
        f = sum(y, 2);
        h = sum((y(:, 1:D - 1) - y(:, 2:D)).^2, 2);
        g = prod(y, 2);
end
end

function value = sumSquaredPrefixes(y)
% Accumulate each squared partial sum in the benchmark order.
value = 0;
for i = 1:size(y, 2)
    value = value + sum(y(:, 1:i), 2).^2;
end
end

function [f, g, h] = evaluateTransformed(x, index)
[ps, D] = size(x);
switch index
    case {12, 21}
        f = sum(x.^2 - 10 .* cos(2 .* pi .* x) + 10, 2);
        g1 = -sum(abs(x), 2) + 4;
        g2 = sum(x.^2, 2) - 4;
        g = [g1, g2];
        h = zeros(ps, 1);
    case {13, 22}
        f = sum(100 .* (x(:, 1:D - 1).^2 - x(:, 2:D)).^2 + (x(:, 1:D - 1) - 1).^2, 2);
        g1 = sum(x.^2 - 10 .* cos(2 .* pi .* x) + 10, 2) - 100;
        g2 = sum(x, 2) - 2 * D;
        g3 = -sum(x, 2) + 5;
        g = [g1, g2, g3];
        h = zeros(ps, 1);
    case {14, 23}
        f = sum(x.^2, 2);
        f = 20 - 20 .* exp(-0.2 .* sqrt(f ./ D)) - exp(sum(cos(2 .* pi .* x), 2) ./ D) + exp(1);
        h = sum(x.^2, 2) - 4;
        g = -abs(x(:, 1)) + sum(x(:, 2:end).^2, 2) + 1;
    case {15, 24}
        f = max(abs(x), [], 2);
        h = cos(f) + sin(f);
        g = sum(x.^2, 2) - 100 * D;
    case {16, 25}
        f = sum(abs(x), 2);
        h = (cos(f) + sin(f)).^2 - exp(cos(f) + sin(f)) - 1 + exp(1);
        g = sum(x.^2, 2) - 100 * D;
    case {17, 26}
        f = 1;
        for i = 1:D
            f = f .* (cos(x(:, i) / sqrt(i)));
        end
        f = sum(x.^2, 2) / 4000 - f + 1;
        dataSum = sum(x.^2, 2);
        g = -sum(sign(abs(x) - (repmat(dataSum, 1, D) - x.^2) - 1), 2) + 1;
        h = sum(x.^2, 2) - 4 * D;
    case {18, 27}
        g1 = -sum(abs(x), 2) + 1;
        g2 = sum(x.^2, 2) - 100 * D;
        sum1 = sum(100 .* (x(:, 1:D - 1).^2 - x(:, 2:D)).^2, 2);
        multi = 1;
        for i = 1:D
            multi = multi .* sin((x(:, i) - 1) * pi).^2;
        end
        h = sum1 + multi;

        x = (abs(x) < 0.5) .* x + (abs(x) >= 0.5) .* (round(x .* 2) ./ 2);
        f = sum(x.^2 - 10 .* cos(2 .* pi .* x) + 10, 2);

        g = [g1, g2];
    case {19, 28}
        f = sum(abs(x).^0.5 + 2 * sin(x.^3), 2);
        g1 = sum(-10 * exp(-0.2 * (x(:, 1:D - 1).^2 + x(:, 2:D).^2).^0.5), 2) + (D - 1) * 10 / exp(-5);
        g2 = sum(sin(2 * x).^2, 2) - 0.5 * D;
        g = [g1, g2];
        h = zeros(ps, 1);
    case 20
        sum1 = sum(0.5 + (sin((x(:, 1:D - 1).^2 + x(:, 2:D).^2).^0.5).^2 - 0.5) ./ (1 + 0.001 * (x(:, 1:D - 1).^2 + x(:, 2:D).^2).^0.5).^2, 2);
        sum2 = 0.5 + (sin((x(:, D).^2 + x(:, 1).^2).^0.5).^2 - 0.5) ./ (1 + 0.001 * (x(:, D).^2 + x(:, 1).^2).^0.5).^2;
        f = sum1 + sum2;
        g1 = cos(sum(x, 2)).^2 - 0.25 * cos(sum(x, 2)) - 0.125;
        g2 = exp(cos(sum(x, 2))) - exp(0.25);
        g = [g1, g2];
        h = zeros(ps, 1);
end
end
