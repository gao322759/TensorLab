function r = sprank(S)
%SPRANK Structural rank of a matrix.
%   R = SPRANK(S) is the structural rank (maximum number of nonzero entries
%   with no two in the same row or column), i.e. the size of a maximum
%   matching in the bipartite graph of the sparsity pattern.
%
%   Algorithm (clean-room): Kuhn's augmenting-path algorithm for maximum
%   bipartite matching on the nonzero pattern (Kuhn 1955), with an explicit
%   stack instead of recursion. No MathWorks sources were consulted.

    if ~(strcmp(class(S), 'double') || strcmp(class(S), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    A = full(S) ~= 0;
    m = size(A, 1);
    n = size(A, 2);

    matchR = zeros(1, m + 1);
    matchC = zeros(1, n + 1);
    r = 0;
    for i = 1:m
        visC = zeros(1, n + 1);
        parentC = zeros(1, n + 1);
        stackR = zeros(1, m + 2);
        sp = 1;
        stackR(1) = i;
        found = 0;
        while sp >= 1 && found == 0
            ri = stackR(sp);
            sp = sp - 1;
            jj = 1;
            while jj <= n && found == 0
                if A(ri, jj) ~= 0 && visC(jj) == 0
                    visC(jj) = 1;
                    parentC(jj) = ri;
                    if matchC(jj) == 0
                        cj = jj;
                        walk = 1;
                        while walk == 1
                            pr = parentC(cj);
                            prevc = matchR(pr);
                            matchR(pr) = cj;
                            matchC(cj) = pr;
                            if prevc == 0
                                walk = 0;
                            else
                                cj = prevc;
                            end
                        end
                        found = 1;
                        r = r + 1;
                    else
                        sp = sp + 1;
                        stackR(sp) = matchC(jj);
                    end
                end
                jj = jj + 1;
            end
        end
    end
end
