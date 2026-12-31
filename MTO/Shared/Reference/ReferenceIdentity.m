function key = ReferenceIdentity(refs, name)
% The existing provenance Reference string records the evidence for caches
% that do not contain the original matrix (aggregates and fixed-point HV).
key = '';
if isempty(refs) || ~usejava('jvm'), return; end
hash = java.security.MessageDigest.getInstance('SHA-256');
point = strcmp(ReferenceRequirement(name),'point');
for r = refs
    if point, x = r.HVPoint; else, x = r.Front; end
    header = [r.Problem,r.Task,size(x,1),size(x,2)];
    hash.update(typecast(double(header),'int8'));
    if ~isempty(x), hash.update(typecast(double(x(:)),'int8')); end
end
key = ['SHA256 ' lower(reshape(dec2hex(typecast(hash.digest(),'uint8'),2).',1,[]))];
end
