% cr_silent.m -- step 2 of the discriminating design: a run() that emits NO warning at all.
% After it, a non-empty lastwarn proves the record survived the run boundary; an empty one
% proves it was cleared at the boundary. This is the only shape that can decide the question.
fprintf('SILENT|hit\n');
