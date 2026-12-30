% Designed based on the open-source code provided by Prof. Gong's team.
% Source: https://wewnyin.github.io/wenyingong/pubs.htm

function [prediction, state] = predictDropoutNetwork(x, net, params)
%PREDICTDROPOUTNETWORK Apply both dropout masks, including during prediction.
% Training reuses the same activations and mask, with no additional draws.
count = size(x, 1);
W = net.W;
B = net.B;
dropP = params.dropP;
[input, ~] = dropout(x, dropP(1));
hidden = max(0, input * W{1} + repmat(B{1}, count, 1));
[masked, rows, cols] = dropout(hidden, dropP(2));
linear = masked * W{2} + repmat(B{2}, count, 1);
% Keep the original exponential expression and its numerical behavior.
activated = (exp(linear) - exp(-linear)) ./ (exp(linear) + exp(-linear));
prediction = activated * W{3} + repmat(B{3}, count, 1);
if nargout > 1
    state.input = input;
    state.hidden = hidden;
    state.masked = masked;
    state.activated = activated;
    state.rows = rows;
    state.cols = cols;
end
end
