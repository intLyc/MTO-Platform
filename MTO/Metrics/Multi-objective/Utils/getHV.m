function score = getHV(PopObj, fmax, fmin)

% This code is modified from PlatEMO(https://github.com/BIMK/PlatEMO).
%------------------------------- Copyright --------------------------------
% Copyright (c) 2022 BIMK Group. You are free to use the PlatEMO for
% research purposes. All publications which use this platform or any code
% in the platform should acknowledge the use of "PlatEMO" and reference "Ye
% Tian, Ran Cheng, Xingyi Zhang, and Yaochu Jin, PlatEMO: A MATLAB platform
% for evolutionary multi-objective optimization [educational forum], IEEE
% Computational Intelligence Magazine, 2017, 12(4): 73-87".
%--------------------------------------------------------------------------

if size(PopObj, 2) ~= size(fmax, 2)
    score = nan;
else
    [N, M] = size(PopObj);
    if nargin >= 3
        fmax(fmax <= fmin) = fmin(fmax <= fmin) +1e-6;
        PopObj = (PopObj - repmat(fmin, N, 1)) ./ repmat((fmax - fmin) * 1.1, N, 1);
        PopObj(any(PopObj > 1, 2), :) = [];
        RefPoint = ones(1, M);
    else
        PopObj(any(PopObj > fmax, 2), :) = [];
        RefPoint = fmax;
    end

    if isempty(PopObj)
        score = 0;
    elseif M < 4
        % Calculate the exact HV value
        pl = sortrows(PopObj);
        S = {1, pl};
        for k = 1:M - 1
            S_ = {};
            for i = 1:size(S, 1)
                Stemp = Slice(cell2mat(S(i, 2)), k, RefPoint);
                for j = 1:size(Stemp, 1)
                    temp(1) = {cell2mat(Stemp(j, 1)) * cell2mat(S(i, 1))};
                    temp(2) = Stemp(j, 2);
                    S_ = Add(temp, S_);
                end
            end
            S = S_;
        end
        score = 0;
        for i = 1:size(S, 1)
            p = Head(cell2mat(S(i, 2)));
            score = score + cell2mat(S(i, 1)) * abs(p(M) - RefPoint(M));
        end
    elseif M == 4
        score = ExactHV4D(PopObj, RefPoint);
    else
        % Estimate the HV value by Monte Carlo estimation
        SampleNum = 1e6;
        MaxValue = RefPoint;
        MinValue = min(PopObj, [], 1);
        Samples = unifrnd(repmat(MinValue, SampleNum, 1), repmat(MaxValue, SampleNum, 1));
        for i = 1:size(PopObj, 1)
            drawnow('limitrate');
            domi = true(size(Samples, 1), 1);
            m = 1;
            while m <= M && any(domi)
                domi = domi & PopObj(i, m) <= Samples(:, m);
                m = m + 1;
            end
            Samples(domi, :) = [];
        end
        score = prod(MaxValue - MinValue) * (1 - size(Samples, 1) / SampleNum);
    end
end
end

function score = ExactHV4D(PopObj, RefPoint)
% Exact union volume of minimization boxes with a common upper corner.
% The caller has removed points above the reference point.
if any(~isfinite(PopObj(:))) || any(~isfinite(RefPoint(:)))
    score = NaN;
    return;
end
PopObj = double(PopObj);
RefPoint = double(RefPoint);
PopObj = unique(PopObj(all(PopObj < RefPoint, 2), :), 'rows');
if isempty(PopObj)
    score = 0;
    return;
elseif size(PopObj, 1) == 1
    score = prod(RefPoint - PopObj);
    return;
end

% Put the two axes with the fewest distinct coordinates on the grid.
levels = cell(1, 4);
index = zeros(size(PopObj));
for d = 1:4
    [levels{d}, ~, index(:, d)] = unique(PopObj(:, d));
end
[~, dims] = sort(cellfun(@numel, levels));
y = dims(1);
z = dims(2);
x = dims(3);
h = dims(4);
dy = diff([levels{y}; RefPoint(y)]);
dz = diff([levels{z}; RefPoint(z)]);
[starts, order] = sort(PopObj(:, x));
dx = diff([starts; RefPoint(x)]);

% Sweep x. On each y-z cell, all active height intervals end at the
% same reference coordinate, so their union has the maximum height.
H = zeros(numel(dy), numel(dz));
score = 0;
for i = 1:numel(order)
    p = order(i);
    j = index(p, y);
    k = index(p, z);
    H(j:end, k:end) = max(H(j:end, k:end), RefPoint(h) - PopObj(p, h));
    % Integrate only after all points with the same x have entered.
    if dx(i) > 0
        score = score + dx(i) * (dy' * H * dz);
    end
end
end

function S = Slice(pl, k, RefPoint)
p = Head(pl);
pl = Tail(pl);
ql = [];
S = {};
while ~isempty(pl)
    ql = Insert(p, k + 1, ql);
    p_ = Head(pl);
    cell_(1, 1) = {abs(p(k) - p_(k))};
    cell_(1, 2) = {ql};
    S = Add(cell_, S);
    p = p_;
    pl = Tail(pl);
end
ql = Insert(p, k + 1, ql);
cell_(1, 1) = {abs(p(k) - RefPoint(k))};
cell_(1, 2) = {ql};
S = Add(cell_, S);
end

function ql = Insert(p, k, pl)
flag1 = 0;
flag2 = 0;
ql = [];
hp = Head(pl);
while ~isempty(pl) && hp(k) < p(k)
    ql = [ql; hp];
    pl = Tail(pl);
    hp = Head(pl);
end
ql = [ql; p];
m = length(p);
while ~isempty(pl)
    q = Head(pl);
    for i = k:m
        if p(i) < q(i)
            flag1 = 1;
        else
            if p(i) > q(i)
                flag2 = 1;
            end
        end
    end
    if ~(flag1 == 1 && flag2 == 0)
        ql = [ql; Head(pl)];
    end
    pl = Tail(pl);
end
end

function p = Head(pl)
if isempty(pl)
    p = [];
else
    p = pl(1, :);
end
end

function ql = Tail(pl)
if size(pl, 1) < 2
    ql = [];
else
    ql = pl(2:end, :);
end
end

function S_ = Add(cell_, S)
n = size(S, 1);
m = 0;
for k = 1:n
    if isequal(cell_(1, 2), S(k, 2))
        S(k, 1) = {cell2mat(S(k, 1)) + cell2mat(cell_(1, 1))};
        m = 1;
        break;
    end
end
if m == 0
    S(n + 1, :) = cell_(1, :);
end
S_ = S;
end
