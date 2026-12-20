% gate_lastwarn_cells.m -- replay the 7 lastwarn gate cells from tests/toolbox_cases/lang.json:105-123
% Read-only on the frozen anchor E223E4F4. No implementation / case / ruler change.
% Purpose: record the BEFORE observation of every existing gate cell that touches lastwarn,
% so the "affected cell set" table is machine-sourced instead of argued.
%
% R13 ADDITION (team-leader 2026-12-11 06:41): cell N4. The original 7 cells could pass a
% wrong empty form: `strcmp(class(o),'char')` alone does not say `numel` is 0, and nothing
% pinned `size`. N4 pins the measured R2026a empty form: `numel==0 && ischar` and
% `size==[0 0]`. R2026a truth (ml_empty_char.out.txt, S5/S1): class=char, size=[0 0],
% numel=0, isempty=1.
disp('BEGIN gate_lastwarn_cells');
fprintf('TLVER|%s\n', version);

% N1  lang.json:110
try
  lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())];
  fprintf('CELL|N1|y1=%d|y2=%d\n', y(1), y(2));
catch e
  fprintf('CELL|N1|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N2  lang.json:111
try
  lastwarn(''); [m,id]=lastwarn(); y=[numel(m) numel(id)];
  fprintf('CELL|N2|y1=%d|y2=%d\n', y(1), y(2));
catch e
  fprintf('CELL|N2|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N3  lang.json:112
try
  lastwarn(''); o=lastwarn(''); y=[numel(o) strcmp(class(o),'char')];
  fprintf('CELL|N3|y1=%d|y2=%d\n', y(1), y(2));
catch e
  fprintf('CELL|N3|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N4  (R13 addition, no lang.json counterpart yet) -- empty form MUST be 0x0 char.
% R17: this cell prints RAW FACTS only. The expectation is NOT typed here; it is derived
% by _derive_n4.ps1 from the R2026a evidence file ml_empty_char.out.txt (line S1), and the
% derived EXPECT_N is compared with the measured ACTUAL_N in the same run. Nothing in this
% script may contain a hand-written expected constant.
try
  lastwarn(''); m=lastwarn; sz=size(m);
  fprintf('CELL|N4|nclass=%s|n1=%d|n2=%d|nnumel=%d|nischar=%d\n', class(m), sz(1), sz(2), numel(m), ischar(m));
catch e
  fprintf('CELL|N4|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% B1  lang.json:115  (emits one Display warning first, then clears, then asserts empty)
try
  warning('x:probe','x'); lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())];
  fprintf('CELL|B1|y1=%d|y2=%d\n', y(1), y(2));
catch e
  fprintf('CELL|B1|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% B2  lang.json:116
try
  lastwarn(''); [m,id]=lastwarn(); y=[isempty(m) isempty(id)];
  fprintf('CELL|B2|y1=%d|y2=%d\n', y(1), y(2));
catch e
  fprintf('CELL|B2|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% A1  lang.json:119  (expects an arity error: 3 outputs)
try
  [m,id,j]=lastwarn();
  fprintf('CELL|A1|NOERR|m_len=%d|id_len=%d\n', numel(m), numel(id));
catch e
  fprintf('CELL|A1|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% A2  lang.json:120  (expects an arity error: 3 inputs)
try
  y=lastwarn('a','b','c');
  fprintf('CELL|A2|NOERR|y=[%s]\n', y);
catch e
  fprintf('CELL|A2|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

disp('END gate_lastwarn_cells');
