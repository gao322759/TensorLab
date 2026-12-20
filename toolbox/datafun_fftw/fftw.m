function varargout = fftw(varargin)
%FFTW Query or set the FFTW planning mode.
%   MODE = fftw('planner') returns the current planner mode.
%   fftw('planner', MODE) sets it (accepted: estimate/measure/patient/
%   exhaustive).  In this build the effective planner is always 'estimate'.
if nargin < 1
    error('MATLAB:minrhs', 'Not enough input arguments.');
end
cmd = cell2mat(varargin(1));
if strcmp(cmd, 'planner')
    if nargin >= 2
        v = cell2mat(varargin(2));
        ok = strcmp(v, 'estimate');
        if ~ok
            ok = strcmp(v, 'measure');
        end
        if ~ok
            ok = strcmp(v, 'patient');
        end
        if ~ok
            ok = strcmp(v, 'exhaustive');
        end
        if ~ok
            error('MATLAB:fftfcn:FirstInputInvalidString', 'Unrecognized planner mode.');
        end
    end
    if nargout > 0
        varargout{1} = 'estimate';
    end
else
    error('MATLAB:fftfcn:FirstInputInvalidString', 'Unrecognized character vector.');
end
end
