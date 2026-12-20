function y = tl_testobj_quad2(x)
%TL_TESTOBJ_QUAD2 Test-only objective: sum((x-[1;2]).^2).
    y = sum((x-[1;2]).^2);
end
