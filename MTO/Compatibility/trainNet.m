function net = trainNet(x, y, Params, net)
%TRAINNET Deprecated. Use trainDropoutNetwork instead.
% This 1.x entry point will be removed in a future release.
% See also trainDropoutNetwork.
net = trainDropoutNetwork(x, y, Params, net);
end
