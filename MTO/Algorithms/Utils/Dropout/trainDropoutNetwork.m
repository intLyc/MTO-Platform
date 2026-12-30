% Designed based on the open-source code provided by Prof. Gong's team.
% Source: https://wewnyin.github.io/wenyingong/pubs.htm

function net = trainDropoutNetwork(x, y, params, net)
%TRAINDROPOUTNETWORK Apply one gradient update to the three-layer network.
count = size(x, 1);
rate = params.learnR;
W = net.W;
B = net.B;
[prediction, state] = predictDropoutNetwork(x, net, params);

residual = prediction - y;
dW{3} = state.activated' * residual;
dB{3} = sum(residual);
delta = (residual * W{3}') .* (1 - state.activated.^2);
dW{2} = state.masked' * delta;
dB{2} = sum(delta);

% Backpropagate through the retained dropout entries and the ReLU.
maskedGradient = delta * W{2}';
hiddenGradient = zeros(size(state.hidden));
for i = 1:length(state.rows)
    row = state.rows(i);
    col = state.cols(i);
    hiddenGradient(row, col) = maskedGradient(row, col) / (1 - params.dropP(2));
end
hiddenGradient(state.hidden <= 0) = 0;
dW{1} = state.input' * hiddenGradient;
dB{1} = sum(hiddenGradient);

decay = 1e-5;
for k = 1:3
    W{k} = W{k} - (decay * W{k} + dW{k}) / count * rate;
    B{k} = B{k} - dB{k} / count * rate;
end
net.W = W;
net.B = B;
end
