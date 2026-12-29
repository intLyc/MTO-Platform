function [data, layout] = mto_read_input(input)
if ischar(input) || isStringScalar(input)
    [data,layout] = mto_load(input);
else
    data = input;
    layout = ValidateMTOData(data);
end
end
