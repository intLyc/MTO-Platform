function value = MToPFileDigest(file)
%MTOPFILEDIGEST SHA-256 of an available source or input file, in bounded memory.
value = '';
if isempty(file) || ~isfile(file) || ~usejava('jvm'), return; end
details = dir(file);
if ~isscalar(details), return; end
% Most recorded sources fit in a single small read. Allow one extra byte
% so a file that grew since dir() cannot be mistaken for the original.
blockSize = min(details.bytes + 1,2^20);
fid = fopen(file, 'rb');
if fid < 0, return; end
cleanup = onCleanup(@() fclose(fid));
md = java.security.MessageDigest.getInstance('SHA-256');
while true
    bytes = fread(fid, blockSize, '*uint8');
    if isempty(bytes), break; end
    md.update(typecast(bytes, 'int8'));
    if numel(bytes) < blockSize, break; end
end
if ftell(fid) == details.bytes
    value = sprintf('%02x',typecast(md.digest(), 'uint8'));
end
end
