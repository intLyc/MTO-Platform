% Designed based on the open-source code provided by Prof. Gong's team.
% Source: https://wewnyin.github.io/wenyingong/pubs.htm

function [net, Params] = SSLT_TrainModel(tr_x, tr_y, Params)

V = size(tr_x, 2); M = size(tr_y, 2);
neuronN = 40; N = size(tr_x, 1); bias1 = 0.1; bias2 = 0;
Params.neuronN = neuronN;
Params.dropP = [0.2, 0.5];
Params.decay = 1e-04; Params.learnR = 0.01;
batchsize = V; Params.batchsize = batchsize;
run = 80000; Params.round = run;

%W
flag = 0;
W{1} = iniA(V, neuronN, flag, bias2); W{2} = iniA(neuronN, neuronN, flag, bias2);
W{3} = iniA(neuronN, M, flag, bias2);
%B
flag = 1;
B{1} = iniA(1, neuronN, flag, bias1); B{2} = iniA(1, neuronN, flag, bias2);
array = iniA(1, M, flag, bias2); B{3} = array(1:M);
%net
net.W = W; net.B = B;
run = 80000;
batchsize = 200;
index = round(1 + rand(1, run * batchsize) * (N - 1));
N = size(tr_x, 1);
for j = 1:run
    x = tr_x(index((j - 1) * batchsize + 1:j * batchsize), :);
    y = tr_y(index((j - 1) * batchsize + 1:j * batchsize), :);
    net = trainNet(x, y, Params, net);
end
end
