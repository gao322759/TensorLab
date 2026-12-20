function tf = isMATLABReleaseOlderThan(rel)
%ISMATLABRELEASEOLDERTHAN True if the running release is older than REL.
%   TF = ISMATLABRELEASEOLDERTHAN(REL) compares the simulated MATLAB release
%   (R2026a) with the release named by the character vector REL (for example
%   'R2020b') and returns logical true when R2026a is older.
%
%   Clean-room implementation.

    d = double(rel);
    n = numel(d);
    if n < 6
        error('MATLAB:isMATLABReleaseOlderThan:invalidRelease', ...
              'Value must be a release name such as ''R2020b''.');
    end
    d2 = d(2) - 48;
    d3 = d(3) - 48;
    d4 = d(4) - 48;
    d5 = d(5) - 48;
    stage = d(6) - 96;
    yr = ((d2 * 10 + d3) * 10 + d4) * 10 + d5;
    key = yr * 10 + stage;
    cur = 20261;
    tf = cur < key;
end
