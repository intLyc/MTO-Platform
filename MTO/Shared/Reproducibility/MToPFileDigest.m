function value = MToPFileDigest(file)
%MTOPFILEDIGEST SHA-256 of an available source or input file, in bounded memory.
value = '';
if isempty(file) || ~isfile(file) || ~usejava('jvm'), return; end
details = dir(file);
fid = fopen(file, 'rb');
if fid < 0, return; end
cleanup = onCleanup(@() fclose(fid));
md = java.security.MessageDigest.getInstance('SHA-256');
while true
    bytes = fread(fid, 2^20, '*uint8');
    if isempty(bytes), break; end
    md.update(typecast(bytes, 'int8'));
end
if isscalar(details) && ftell(fid) == details.bytes
    value = lower(reshape(dec2hex(typecast(md.digest(), 'uint8'),2).',1,[]));
end
end
