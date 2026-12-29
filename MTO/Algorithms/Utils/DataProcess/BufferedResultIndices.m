function source = BufferedResultIndices(resultNum, available)
%BUFFEREDRESULTINDICES Use the same recorded slots for solutions and FE.
source = zeros(1, resultNum);
lastSource = available(1);
for k = 1:resultNum
    if any(available == k)
        lastSource = k;
    end
    source(k) = lastSource;
end
end
