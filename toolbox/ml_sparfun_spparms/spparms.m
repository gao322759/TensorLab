function v = spparms(key)
%SPPARMS Sparse matrix parameters.
%   V = SPPARMS(KEY) returns the value of the sparse-matrix parameter
%   named KEY. The supported keys and their default values are
%   'spumoni' (0), 'thr_rel' (1.1) and 'thr_abs' (1).
%
%   Algorithm (clean-room): documented default table for the sparse
%   parameters (defaults as observed in R2026a). Setting parameters
%   (SPPARMS(KEY,VALUE)) and the remaining keywords of the full parameter
%   vector are a documented gap, because the kernel cannot dispatch on the
%   number of input arguments. No MathWorks sources were consulted.
%
%   See also SPALLOC, SPRANK.

    if ~(strcmp(class(key), 'char'))
        error('MATLAB:spparms:InvalidKey', 'The parameter name must be a character vector.');
    end

    v = 0;
    if strcmp(key, 'spumoni')
        v = 0;
    elseif strcmp(key, 'thr_rel')
        v = 1.1;
    elseif strcmp(key, 'thr_abs')
        v = 1;
    elseif strcmp(key, 'default')
        v = 0;
    else
        error('MATLAB:spparms:UnknownKey', 'Unknown sparse parameter name.');
    end
end
