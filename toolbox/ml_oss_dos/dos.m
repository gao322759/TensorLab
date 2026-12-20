function [status, output] = dos(command)
%DOS Execute an operating system command and return its status and output.
[status, output] = system(command);
end
