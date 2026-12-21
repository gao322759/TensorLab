% ml_rand_state_refs.m
% ---------------------------------------------------------------------------
% Generate MATLAB-side reference rand states for the TL-L2-RAND-TWISTER-PARITY
% generator replacement: 4 seeds x 624 MT19937 words = 2496 words.
%
% Evidence / specification (repo-relative):
%   docs/review/2026-12-11-l2-rand-twister-parity/RAND-PARITY-R1-ML-BASELINE.md
%     - section 0: MATLAB path, ASCII work dir F:\tl_tmp\lastwarn\rand
%       (pit 89: CJK path/content breaks MATLAB), seed set 0,1,42,20261211,
%       %.17g value format.
%     - section 1: hard anchor A1 rng(0,'twister'); rand =
%       0.81472368639317894. The R1 hex 7BBA8A683712EA3F is x86/x64
%       little-endian memory byte order; num2hex prints canonical IEEE 754
%       big-endian byte order, 3FEA1237688ABA7B.
%     - section 3: seed 0 special case mt[0]=5489, otherwise mt[0]=seed.
%     - section 4: State is 625x1 uint32 = 624 words mt[0..623] + index field
%       (624 at rest); 4 seeds x 624 = 2496 words compared equal; first5 words.
%   docs/review/2026-12-11-l2-rand-twister-parity/RAND-GENERATOR-MITIGATION-PLAN.md
%     - risk controls for switching the TL generator; this reference JSON/CSV
%       is the ML baseline input for the before/after parity comparison
%       (the "4 seed x 624 word" state-level format itself is defined in the
%       R1 baseline doc section 4, not in the mitigation plan).
%
% rng algorithm / version note:
%   MATLAB does not expose a separate "rng algorithm version" number.
%   rng(s,'twister') is the Mersenne Twister MT19937, 32-bit word.
%   The State vector is 625x1 uint32: elements 1..624 = mt[0..623],
%   element 625 = index/position field (observed 624 on a freshly seeded
%   stream at rest). This script records ver(), version('-release'),
%   rng().Type and the observed state size so the producing runtime is pinned
%   in every output file.
%
% Output directory:
%   getenv('TL_RAND_REF_OUT') if non-empty; otherwise
%   F:\tl_tmp\tl_rand_ref\<stamp> (created if missing).
%   The PowerShell collector sets TL_RAND_REF_OUT to an ASCII work directory
%   and copies the artifacts back into the return folder.
%
% Outputs (in outDir):
%   rand_states_4x624_<stamp>.csv
%       Long table with header: seed,word_index_0_based,word_dec
%       4*624 = 2496 data rows.
%   rand_states_4x624_<stamp>.json
%       Machine-readable: meta (versions, layout, source docs, output dir)
%       plus one record per seed (index field, default-path equality, first5
%       words, first5 rand values as %.17g strings, full 624-word array).
%   rand_states_summary_<stamp>.txt
%       Human-readable anchors in the R1 section 4 STATE/IDX/ANCHOR style.
%
% Run from Windows (this file is intentionally ASCII-only):
%   "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" ...
%       -sd F:\tl_tmp\tl_rand_ref\<stamp> -batch ml_rand_state_refs
% ---------------------------------------------------------------------------

stamp = datestr(now, 'yyyymmdd-HHMMSS');
generatedLocal = datestr(now, 'yyyy-mm-ddTHH:MM:SS');

outDir = getenv('TL_RAND_REF_OUT');
if isempty(outDir)
    outDir = fullfile('F:\tl_tmp\tl_rand_ref', stamp);
end
if exist(outDir, 'dir') ~= 7
    mkdir(outDir);
end

matlabVersion = version;
matlabRelease = version('-release');
rngTypeAtStart = '';
try
    r0 = rng;
    rngTypeAtStart = r0.Type;
catch exception
    rngTypeAtStart = ['<rng query failed: ' exception.message '>'];
end

seeds = [0, 1, 42, 20261211];
wordsPerSeed = 624;

% R1 section 4 first-five state words (verbatim baseline, used as hard sanity).
expectedFirst5 = [ ...
    5489,        1301868182, 2938499221, 2950281878, 1875628136; ...
    1,           1812433254, 3713160357, 3109174145,   64984499; ...
    42,          3107752595, 1895908407, 3900362577, 3030691166; ...
    20261211,    1922565096, 4151327727, 3805081631, 2283648784  ...
];

% R1 section 1 A1 bit anchor. Keep the documented memory-order hex as the
% source constant, then reverse its byte pairs for canonical num2hex output.
expectedA1Value = '0.81472368639317894';
expectedA1MemoryHex = '7BBA8A683712EA3F';
expectedA1MemoryBytes = uint8(hex2dec(reshape(expectedA1MemoryHex, 2, []).'));
expectedA1CanonicalHex = sprintf('%02X', expectedA1MemoryBytes(end:-1:1));

warnings = {};

% Preallocate long CSV rows: seed, word_index_0_based, word_dec.
csvSeed = zeros(numel(seeds) * wordsPerSeed, 1);
csvIndex = zeros(numel(seeds) * wordsPerSeed, 1);
csvWord = zeros(numel(seeds) * wordsPerSeed, 1);
csvRow = 0;

seedRecords = repmat(struct( ...
    'seed', 0, ...
    'indexField', 624, ...
    'indexAtRestIs624', true, ...
    'defaultPathStateEqual', true, ...
    'first5Words', zeros(1, 5), ...
    'first5Rand17g', {{'', '', '', '', ''}}, ...
    'anchorA1Applicable', false, ...
    'anchorA1Ok', false, ...
    'anchorA1Hex', '', ...
    'words', zeros(1, wordsPerSeed)), numel(seeds), 1);

summaryLines = {};
summaryLines{end+1} = ['RAND_REF_GENERATED ' generatedLocal];
summaryLines{end+1} = ['STAMP|' stamp];
summaryLines{end+1} = ['OUTDIR|' outDir];
summaryLines{end+1} = ['MATLAB_VERSION|' matlabVersion];
summaryLines{end+1} = ['MATLAB_RELEASE|' matlabRelease];
summaryLines{end+1} = ['RNG_TYPE_AT_START|' rngTypeAtStart];
summaryLines{end+1} = 'GENERATOR|MT19937 32-bit (rng(s,''twister''))';
summaryLines{end+1} = 'STATE_LAYOUT|625x1 uint32 = words 1..624 mt[0..623] + element 625 index';
summaryLines{end+1} = sprintf('SEED_COUNT|%d|WORDS_PER_SEED|%d|TOTAL_WORDS|%d', ...
    numel(seeds), wordsPerSeed, numel(seeds) * wordsPerSeed);

for i = 1:numel(seeds)
    s = seeds(i);

    % Explicit twister path.
    rng(s, 'twister');
    stTwister = rng;
    if ~strcmp(stTwister.Type, 'twister')
        error('ml_rand_state_refs:BadRngType', ...
            'Seed %d: rng(s,''twister'') Type is "%s", expected "twister".', s, stTwister.Type);
    end
    stateU32 = stTwister.State(:);
    if numel(stateU32) ~= 625
        error('ml_rand_state_refs:BadStateLength', ...
            'Seed %d: state length %d, expected 625 (R1 section 4).', s, numel(stateU32));
    end

    % Convert uint32 to double BEFORE arithmetic (R1 section 8 saturation pit).
    words = double(stateU32(1:wordsPerSeed));
    indexField = double(stateU32(625));

    if ~isequal(words(1:5).', expectedFirst5(i, :))
        fprintf(2, 'FATAL first5 word mismatch for seed %d.\n', s);
        fprintf(2, 'observed: %s\n', mat2str(words(1:5).'));
        fprintf(2, 'expected: %s\n', mat2str(expectedFirst5(i, :)));
        error('ml_rand_state_refs:First5Mismatch', ...
            'First-five state words mismatch for seed %d; refusing to emit a misleading reference (expected R2026a MT19937).', s);
    end

    indexAtRestIs624 = (indexField == 624);
    if ~indexAtRestIs624
        msg = sprintf('Seed %d: index field at rest = %d, expected 624 per R1 section 4; recorded, not fatal.', s, indexField);
        warnings{end+1} = msg; %#ok<SAGROW>
        summaryLines{end+1} = ['IDX_WARN|' msg];
    end

    % Default rng(s) path must be the same stream as rng(s,'twister') (R1 section 7).
    rng(s);
    stDefault = rng;
    defaultPathEqual = isequal(stDefault.State, stTwister.State) && ...
        strcmp(stDefault.Type, stTwister.Type);
    if ~defaultPathEqual
        msg = sprintf('Seed %d: rng(s) state differs from rng(s,''twister'').', s);
        warnings{end+1} = msg; %#ok<SAGROW>
        summaryLines{end+1} = ['DEFAULT_PATH_WARN|' msg];
    end

    % Fresh stream, first five rand values in %.17g (R1 section 0 format).
    rng(s, 'twister');
    v5 = rand(1, 5);
    v5str = cell(1, 5);
    for k = 1:5
        v5str{k} = sprintf('%.17g', v5(k));
    end

    anchorApplicable = (s == 0);
    anchorOk = false;
    anchorHex = '';
    if anchorApplicable
        rng(0, 'twister');
        a1 = rand;
        anchorHex = upper(num2hex(a1));
        anchorStr = sprintf('%.17g', a1);
        anchorOk = strcmp(anchorStr, expectedA1Value) && ...
            strcmp(anchorHex, expectedA1CanonicalHex);
        if ~anchorOk
            error('ml_rand_state_refs:A1Anchor', ...
                ['Hard anchor A1 failed: value=%s num2hex=%s ' ...
                 'expected value=%s canonicalIEEE754Hex=%s ' ...
                 '(R1 memory-order hex=%s; byte order must not be mixed)'], ...
                anchorStr, anchorHex, expectedA1Value, ...
                expectedA1CanonicalHex, expectedA1MemoryHex);
        end
    end

    % Fill CSV long table.
    for j = 1:wordsPerSeed
        csvRow = csvRow + 1;
        csvSeed(csvRow) = s;
        csvIndex(csvRow) = j - 1;   % mt[] is zero-based in the R1 formulas
        csvWord(csvRow) = words(j);
    end

    rec = seedRecords(i);
    rec.seed = s;
    rec.indexField = indexField;
    rec.indexAtRestIs624 = indexAtRestIs624;
    rec.defaultPathStateEqual = defaultPathEqual;
    rec.first5Words = words(1:5).';
    rec.first5Rand17g = v5str;
    rec.anchorA1Applicable = anchorApplicable;
    rec.anchorA1Ok = anchorOk;
    rec.anchorA1Hex = anchorHex;
    rec.words = words.';
    seedRecords(i) = rec;

    summaryLines{end+1} = sprintf('STATE|seed=%-10d|first5=%s', s, strtrim(sprintf('%d ', words(1:5))));
    summaryLines{end+1} = sprintf('IDX|seed=%-10d|indexField=%d|indexAtRest624=%d|defaultPathEqual=%d', ...
        s, indexField, indexAtRestIs624, defaultPathEqual);
    if anchorApplicable
        summaryLines{end+1} = sprintf('ANCHOR|seed=0|A1_OK=%d|value=0.81472368639317894|hex=%s', anchorOk, anchorHex);
    end
end

% ---------------------------------------------------------------------------
% CSV output (2496 rows)
% ---------------------------------------------------------------------------
csvPath = fullfile(outDir, sprintf('rand_states_4x624_%s.csv', stamp));
fid = fopen(csvPath, 'w', 'n', 'UTF-8');
if fid < 0
    error('ml_rand_state_refs:OpenCsv', 'Cannot open CSV for write: %s', csvPath);
end
fprintf(fid, 'seed,word_index_0_based,word_dec\n');
for r = 1:csvRow
    fprintf(fid, '%d,%d,%d\n', csvSeed(r), csvIndex(r), csvWord(r));
end
fclose(fid);

% ---------------------------------------------------------------------------
% JSON output (meta + full words)
% ---------------------------------------------------------------------------
meta = struct();
meta.generatedAtLocal = generatedLocal;
meta.stamp = stamp;
meta.matlabVersion = matlabVersion;
meta.matlabRelease = matlabRelease;
meta.rngTypeAtStart = rngTypeAtStart;
meta.generator = 'Mersenne Twister MT19937 (32-bit words); rng(s,''twister'')';
meta.stateLayout = '625x1 uint32: elements 1..624 = mt[0..623], element 625 = index field';
meta.seedCount = numel(seeds);
meta.wordsPerSeed = wordsPerSeed;
meta.totalWords = numel(seeds) * wordsPerSeed;
meta.seeds = seeds;
meta.valueFormat = '%.17g';
meta.csvHeader = 'seed,word_index_0_based,word_dec';
meta.sourceDocs = { ...
    'docs/review/2026-12-11-l2-rand-twister-parity/RAND-PARITY-R1-ML-BASELINE.md sections 0,1,3,4,7,8'; ...
    'docs/review/2026-12-11-l2-rand-twister-parity/RAND-GENERATOR-MITIGATION-PLAN.md' ...
};
meta.outputDir = outDir;
meta.warnings = warnings;

doc = struct();
doc.meta = meta;
doc.seeds = seedRecords;

jsonText = jsonencode(doc, 'PrettyPrint', true);
jsonPath = fullfile(outDir, sprintf('rand_states_4x624_%s.json', stamp));
fid = fopen(jsonPath, 'w', 'n', 'UTF-8');
if fid < 0
    error('ml_rand_state_refs:OpenJson', 'Cannot open JSON for write: %s', jsonPath);
end
fprintf(fid, '%s', jsonText);
fclose(fid);

% ---------------------------------------------------------------------------
% Human summary
% ---------------------------------------------------------------------------
summaryLines{end+1} = ['CSV|' csvPath];
summaryLines{end+1} = ['JSON|' jsonPath];
summaryLines{end+1} = 'RAND_REF_DONE';
txtPath = fullfile(outDir, sprintf('rand_states_summary_%s.txt', stamp));
fid = fopen(txtPath, 'w', 'n', 'UTF-8');
if fid < 0
    error('ml_rand_state_refs:OpenTxt', 'Cannot open summary for write: %s', txtPath);
end
for i = 1:numel(summaryLines)
    fprintf(fid, '%s\n', summaryLines{i});
end
fclose(fid);

fprintf('RAND_REF_OUTPUT_CSV=%s\n', csvPath);
fprintf('RAND_REF_OUTPUT_JSON=%s\n', jsonPath);
fprintf('RAND_REF_OUTPUT_TXT=%s\n', txtPath);
fprintf('RAND_REF_DONE seeds=%d wordsPerSeed=%d totalWords=%d\n', ...
    numel(seeds), wordsPerSeed, numel(seeds) * wordsPerSeed);
