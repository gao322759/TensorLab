function h5create(filename, dataset, sz, varargin)
%H5CREATE Create an HDF5 dataset.
%   H5CREATE(FILENAME,DATASET,SIZE) creates a dataset of the given size and
%   fills it with zeros.  Name-value pairs 'Datatype' and 'FillValue' are
%   supported for numeric data.
%
%   Clean-room implementation: the dataset is materialised by writing a
%   zero/fill array through the kernel H5WRITE.  Documented gap: chunking,
%   compression, 'TextEncoding', string datasets and the "dataset already
%   exists" check are not implemented.

    if nargin < 3
        error('MATLAB:h5create:notEnoughInputs', 'H5CREATE requires FILENAME, DATASET and SIZE.');
    end
    szv = reshape(sz, 1, numel(sz));
    dtype = 'double';
    fill = 0;
    nv = numel(varargin);
    k = 1;
    while k <= nv
        nm = char(varargin{k});
        if strcmpi(nm, 'Datatype')
            dtype = char(varargin{k + 1});
        elseif strcmpi(nm, 'FillValue')
            fill = varargin{k + 1};
        end
        k = k + 2;
    end
    if strcmpi(dtype, 'uint8')
        data = zeros(szv, 'uint8');
    elseif strcmpi(dtype, 'int8')
        data = zeros(szv, 'int8');
    elseif strcmpi(dtype, 'uint16')
        data = zeros(szv, 'uint16');
    elseif strcmpi(dtype, 'int16')
        data = zeros(szv, 'int16');
    elseif strcmpi(dtype, 'uint32')
        data = zeros(szv, 'uint32');
    elseif strcmpi(dtype, 'int32')
        data = zeros(szv, 'int32');
    elseif strcmpi(dtype, 'uint64')
        data = zeros(szv, 'uint64');
    elseif strcmpi(dtype, 'int64')
        data = zeros(szv, 'int64');
    elseif strcmpi(dtype, 'single')
        data = zeros(szv, 'single');
    elseif strcmpi(dtype, 'double')
        data = zeros(szv);
    else
        error('MATLAB:h5create:invalidDatatype', 'Unsupported DATATYPE.');
    end
    if fill ~= 0
        data = data + fill;
    end
    h5write(filename, dataset, data);
end
