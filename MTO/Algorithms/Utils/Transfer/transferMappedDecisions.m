function transferred = transferMappedDecisions(source, target, sourceDim, targetDim, nTransfer, sourceIndex, option)
%TRANSFERMAPPEDDECISIONS Map donor coordinates into copies of target individuals.
sourceDec = reshape([source.Dec], sourceDim, []);
targetDec = reshape([target.Dec], targetDim, []);
sourceMax = max(sourceDec, [], 2)';
sourceMin = min(sourceDec, [], 2)';
targetMax = max(targetDec, [], 2)';
targetMin = min(targetDec, [], 2)';
sourceRange = sourceMax - sourceMin;
targetRange = targetMax - targetMin;
sourceMean = mean(sourceDec, 2)';
targetMean = mean(targetDec, 2)';
transferred = target(1:nTransfer);

% A repeated mapping rescales the same bounds more than once, in order.
if option ~= 0
    for i = 1:targetDim
        j = sourceIndex(i);
        scale = targetRange(i) / sourceRange(j);
        sourceMax(j) = (sourceMax(j) - sourceMean(j)) * scale + sourceMean(j);
        sourceMin(j) = (sourceMin(j) - sourceMean(j)) * scale + sourceMean(j);
    end
end
for n = 1:nTransfer
    for i = 1:targetDim
        j = sourceIndex(i);
        value = source(n).Dec(j);
        if option ~= 0
            value = (value - sourceMean(j)) * (targetRange(i) / sourceRange(j)) + sourceMean(j);
        end
        overlaps = option ~= 0 && ...
            ((sourceMin(j) <= targetMax(i) && sourceMax(j) >= targetMax(i) && sourceMean(j) <= targetMax(i)) || ...
             (sourceMax(j) >= targetMin(i) && sourceMin(j) <= targetMin(i) && sourceMean(j) >= targetMin(i)));
        if ~overlaps
            value = value + targetMean(i) - sourceMean(j);
        end
        transferred(n).Dec(i) = clipNormalizedDecisions(value);
    end
end
end
