function y = tl_testobj_quad3(x)
%TL_TESTOBJ_QUAD3 Test-only objective: sum((x-[1;2;3]).^2).
    y = sum((x-[1;2;3]).^2);
end
