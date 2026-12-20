function [status, output] = unix(command)
%UNIX Execute an operating system command and return its status and output.
[status, output] = system(command);
end
