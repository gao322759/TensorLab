function [p, q, r, s] = dmperm(A)
%DMPERM Dulmage-Mendelsohn decomposition of a sparse matrix.
%   P = DMPERM(A) returns a row permutation.  [P,Q,R,S] = DMPERM(A) also
%   returns the column permutation Q and the block boundary vectors R and S
%   of the coarse decomposition: block k holds rows P(R(k):R(k+1)-1) and
%   columns Q(S(k):S(k+1)-1), ordered as underdetermined blocks, square
%   blocks and overdetermined blocks.
%
%   Algorithm (clean-room): maximum bipartite matching followed by the
%   Dulmage-Mendelsohn decomposition - A. L. Dulmage and N. S. Mendelsohn,
%   "Coverings of bipartite graphs", Canad. J. Math. 10 (1958) 517-534;
%   block form as in A. Pothen and C.-J. Fan, "Computing the block
%   triangular form of a sparse matrix", ACM TOMS 16(4), 1990.  The square
%   blocks are the strongly connected components of the matched column
%   graph, obtained here from its transitive closure.
%   No MathWorks sources were consulted.
%
%   See also SPRANK, COLAMD, AMD.

arguments
    A
end

[m, n] = size(A);
B = zeros(m, n);
[ii, jj] = find(A);
t = 1;
while t <= numel(ii)
    B(ii(t), jj(t)) = 1;
    t = t + 1;
end

% ---- maximum bipartite matching (augmenting paths, BFS) ----
matchr = zeros(1, m + 1);
matchc = zeros(1, n + 1);
s0 = 1;
while s0 <= m
    if matchr(s0) == 0
        seenC = zeros(1, n + 1);
        parentC = zeros(1, n + 1);
        queue = zeros(1, m + 1);
        seenR = zeros(1, m + 1);
        queue(1) = s0;
        seenR(s0) = 1;
        head = 1;
        tail = 1;
        found = 0;
        jf = 0;
        while head <= tail && found == 0
            u = queue(head);
            head = head + 1;
            cols = find(B(u, :));
            t = 1;
            while t <= numel(cols)
                j = cols(t);
                if seenC(j) == 0
                    seenC(j) = 1;
                    parentC(j) = u;
                    if matchc(j) == 0
                        found = 1;
                        jf = j;
                        t = numel(cols) + 1;
                    else
                        u2 = matchc(j);
                        if seenR(u2) == 0
                            seenR(u2) = 1;
                            tail = tail + 1;
                            queue(tail) = u2;
                        end
                        t = t + 1;
                    end
                else
                    t = t + 1;
                end
            end
        end
        if found == 1
            j = jf;
            while j ~= 0
                u = parentC(j);
                pj = matchr(u);
                matchr(u) = j;
                matchc(j) = u;
                j = pj;
            end
        end
    end
    s0 = s0 + 1;
end

% ---- underdetermined part: alternating reach from unmatched columns ----
vC = zeros(1, n + 1);
vR = zeros(1, m + 1);
ordC = zeros(1, n + 1);
ordR = zeros(1, m + 1);
nordC = 0;
nordR = 0;
qc = zeros(1, n + 1);
head = 1;
tail = 0;
j = 1;
while j <= n
    if matchc(j) == 0
        vC(j) = 1;
        nordC = nordC + 1;
        ordC(nordC) = j;
        tail = tail + 1;
        qc(tail) = j;
    end
    j = j + 1;
end
while head <= tail
    j = qc(head);
    head = head + 1;
    rows = find(B(:, j))';
    t = 1;
    while t <= numel(rows)
        u = rows(t);
        if vR(u) == 0
            vR(u) = 1;
            nordR = nordR + 1;
            ordR(nordR) = u;
            k = matchr(u);
            if k ~= 0 && vC(k) == 0
                vC(k) = 1;
                nordC = nordC + 1;
                ordC(nordC) = k;
                tail = tail + 1;
                qc(tail) = k;
            end
        end
        t = t + 1;
    end
end

% ---- overdetermined part: alternating reach from unmatched rows ----
vC2 = zeros(1, n + 1);
vR2 = zeros(1, m + 1);
ordC2 = zeros(1, n + 1);
ordR2 = zeros(1, m + 1);
n2C = 0;
n2R = 0;
qr = zeros(1, m + 1);
head = 1;
tail = 0;
u = 1;
while u <= m
    if matchr(u) == 0
        vR2(u) = 1;
        n2R = n2R + 1;
        ordR2(n2R) = u;
        tail = tail + 1;
        qr(tail) = u;
    end
    u = u + 1;
end
while head <= tail
    u = qr(head);
    head = head + 1;
    cols = find(B(u, :));
    t = 1;
    while t <= numel(cols)
        j = cols(t);
        if vC2(j) == 0
            vC2(j) = 1;
            n2C = n2C + 1;
            ordC2(n2C) = j;
            u2 = matchc(j);
            if u2 ~= 0 && vR2(u2) == 0
                vR2(u2) = 1;
                n2R = n2R + 1;
                ordR2(n2R) = u2;
                tail = tail + 1;
                qr(tail) = u2;
            end
        end
        t = t + 1;
    end
end

% ---- square part: transitive closure of the matched column graph ----
sqC = zeros(1, n + 1);
nsq = 0;
j = 1;
while j <= n
    if vC(j) == 0 && vC2(j) == 0
        nsq = nsq + 1;
        sqC(nsq) = j;
    end
    j = j + 1;
end
Reach = zeros(nsq + 1, nsq + 1);
a = 1;
while a <= nsq
    j = sqC(a);
    cols = find(B(matchc(j), :));
    t = 1;
    while t <= numel(cols)
        c = 1;
        while c <= nsq
            if sqC(c) == cols(t)
                Reach(a, c) = 1;
                c = nsq + 1;
            else
                c = c + 1;
            end
        end
        t = t + 1;
    end
    a = a + 1;
end
k = 1;
while k <= nsq
    a = 1;
    while a <= nsq
        if Reach(a, k) == 1
            Reach(a, :) = ((Reach(a, :) + Reach(k, :)) > 0);
        end
        a = a + 1;
    end
    k = k + 1;
end

% ---- strongly connected components and their topological order ----
comp = zeros(1, nsq + 1);
ncomp = 0;
a = 1;
while a <= nsq
    if comp(a) == 0
        ncomp = ncomp + 1;
        comp(a) = ncomp;
        b = a + 1;
        while b <= nsq
            if comp(b) == 0 && Reach(a, b) == 1 && Reach(b, a) == 1
                comp(b) = ncomp;
            end
            b = b + 1;
        end
    end
    a = a + 1;
end
placed = zeros(1, ncomp + 1);
sqOrder = zeros(1, nsq + 1);
nsqo = 0;
step = 1;
while step <= ncomp
    pick = 0;
    cid = 1;
    while cid <= ncomp
        if placed(cid) == 0 && pick == 0
            hasin = 0;
            b = 1;
            while b <= nsq
                if comp(b) == cid
                    a = 1;
                    while a <= nsq
                        if comp(a) ~= cid && Reach(a, b) == 1 && placed(comp(a)) == 0
                            hasin = 1;
                        end
                        a = a + 1;
                    end
                end
                b = b + 1;
            end
            if hasin == 0
                pick = cid;
            end
        end
        cid = cid + 1;
    end
    if pick == 0
        pick = 1;
        while placed(pick) == 1
            pick = pick + 1;
        end
    end
    placed(pick) = 1;
    b = 1;
    while b <= nsq
        if comp(b) == pick
            nsqo = nsqo + 1;
            sqOrder(nsqo) = b;
        end
        b = b + 1;
    end
    step = step + 1;
end

% ---- assemble permutations and block boundaries ----
if m == 0 || n == 0
    p = zeros(1, m);
    q = zeros(1, n);
    r = 1;
    s = 1;
    return;
end
pcol = zeros(m + 1, 1);
qcol = zeros(n + 1, 1);
rb = zeros(1, m + n + 2);
sb = zeros(1, m + n + 2);
rb(1) = 1;
sb(1) = 1;
nb = 0;
np = 0;
nq = 0;
if nordR + nordC > 0
    t = 1;
    while t <= nordR
        np = np + 1;
        pcol(np) = ordR(t);
        t = t + 1;
    end
    t = 1;
    while t <= nordC
        nq = nq + 1;
        qcol(nq) = ordC(t);
        t = t + 1;
    end
    nb = nb + 1;
    rb(nb + 1) = 1 + np;
    sb(nb + 1) = 1 + nq;
end
t = 1;
while t <= nsqo
    a = sqOrder(t);
    j = sqC(a);
    np = np + 1;
    nq = nq + 1;
    pcol(np) = matchc(j);
    qcol(nq) = j;
    lastone = 0;
    if t == nsqo
        lastone = 1;
    else
        if comp(sqOrder(t + 1)) ~= comp(a)
            lastone = 1;
        end
    end
    if lastone == 1
        nb = nb + 1;
        rb(nb + 1) = 1 + np;
        sb(nb + 1) = 1 + nq;
    end
    t = t + 1;
end
if n2R + n2C > 0
    t = 1;
    while t <= n2R
        np = np + 1;
        pcol(np) = ordR2(t);
        t = t + 1;
    end
    t = 1;
    while t <= n2C
        nq = nq + 1;
        qcol(nq) = ordC2(t);
        t = t + 1;
    end
    nb = nb + 1;
    rb(nb + 1) = 1 + np;
    sb(nb + 1) = 1 + nq;
end

tmp = pcol(1:m);
p = reshape(tmp, 1, m);
tmp = qcol(1:n);
q = reshape(tmp, 1, n);
r = rb(1:(nb + 1));
s = sb(1:(nb + 1));

end
