// 追加 §9.4（变异体登记，证据位进 docs）与 §9.5（ML/TL_PRIMS 行数/行尾口径）。
const fs = require("node:fs");
const P = "docs/review/2026-12-09-p0-elfun-1/REPORT.md";
let s = fs.readFileSync(P, "utf8");

const rows = [
  ["acot", 2126, 53, "7F66678346AAF0F55C485CF2C24AB3C008D903AC307518EF4FB63FA2A0CDC344", 1718, "D539AD074042F0B89A9D9942B6959EAE05AB2E697DB53733258A543A1074E919", "`pi/2`", "±0 一律 → `+pi/2`（当前：`sign(1/real(x))*pi/2`，`-0` 给 `-pi/2`）"],
  ["acotd", 1914, 51, "03C8E403F77200BD07D21F3392E102033D488DE368934A9DBD19BB4BA1762D49", 1512, "F9AFCD8A30805DA6E2C3F3812AAD307F53CC00A264BCEEA7375A4FAD6DC2E02B", "`90`", "±0 一律 → `90`（当前：`-0` 给 `-90`）"],
  ["acoth", 2266, 56, "51D915E0212D79CD7822354507B0262349BED66F7C3B5F29CAF7BDAAC5A1C724", 1822, "066D05263FD89C0246C7868FCB700A48309B9D6A7B2B8B94832DEC7BA5F1F900", "`complex(0, pi/2)`", "±0 一律 → `+i*pi/2`（当前：`-0` 给 `-i*pi/2`）"],
  ["acsch", 1491, 42, "65D3D881C74AE765A7F9668E02353CCF0630F881DEEBF846ED66C86C2BE32ECD", 1086, "384E7EBF0D3CB99E6D72C47BBB07E494720F00EC1EECAEC75671C1F9DEDA8BEE", "`Inf`", "±0 一律 → `+Inf`（当前：`-0` 给 `-Inf`）"],
  ["asech", 1697, 49, "2152F76A511EC801BDE689D34A88FD2FA029256BB8A029627B98B1DCC49D8173", 1292, "D893F6F4B6E0A16EF32BE91CFECF543C6E141E5FA4DBC30FFBEA8BF99B672C10", "`Inf`", "±0 一律 → `Inf`（当前：`+0`→`Inf`、`-0`→`NaN`）"],
  ["acsc", 1797, 46, "94B32392564C2F50E8B09C5825087B0FD09470D21F946703CE61E1B09635C42E", 1344, "C523D9BDB729E1C349FC15F03F5362F2375960AC3795CF79602891F77334264E", "`complex(pi/2, -Inf)`", "±0 一律 → `pi/2 - i*Inf`（当前：`-0` 给 `-pi/2 + i*Inf`）"],
  ["acscd", 1790, 46, "20323DF394A8583529A0CA628CC740E0FB569ACE3270F29825F6A98AEE0891EB", 1343, "D6F7B39C4B7AF886DF45169B175E5FF592AE2CC1537350D6C2B72A726B036A10", "`complex(90, -Inf)`", "±0 一律 → `90 - i*Inf`（当前：`-0` 给 `-90 + i*Inf`）"],
  ["asec", 1961, 53, "812E04844152CC65D4299814C3667E1B05880E88EF10899982046E35031B6147", 1520, "D8EC4CD1F96B3A34CE5D30FDEE39E851E11F7D5F572DFD6130C10D422D65EEDB", "`complex(0, Inf)`", "±0 一律 → `0 + i*Inf`（当前：`-0` 给 `pi - i*Inf`）"],
  ["asecd", 1896, 52, "3725DD30AE930726DF1B19FF830CB251A1B5D3941AFFDB16CA97DDE32249CA28", 1455, "920DA6E3069BBE2490AF609796D6FDB0CFAEE25DCDAB2B308852572073762D68", "`complex(0, Inf)`", "±0 一律 → `0 + i*Inf`（当前：`-0` 给 `180 - i*Inf`）"],
];

const tbl = rows
  .map(
    ([f, mb, mlf, msha, kb, ksha, konst, diff]) =>
      `| \`mutants/${f}.m\` | ${mb.toLocaleString("en-US")} | ${mlf} | 0 | \`${msha}\` | ${kb.toLocaleString("en-US")} | \`${ksha}\` | ${diff} |`
  )
  .join("\n");

const S = `
### §9.4 变异体登记（**证据位在 docs，不依赖 \`.tmp\`**）

生成方式 \`gen_elfun_mutants.cjs\` → \`.tmp\\elfun_mutants\\\` → 交付副本 \`docs\\review\\2026-12-09-p0-elfun-1\\mutants\\\`（\`.tmp\` 可能被清，**本目录才是交付位**）。

**单点变更校验（必须只改一处语义）**：\`verify_mutants_single_change.cjs\` 从每个 mutant 里剥掉追加块后与主树 \`.m\` 逐字节比较 ⇒ **9/9 \`only_block_removed_equals_main=true\`**，追加块一律 13 行（\`VERIFY_MUTANTS.out.txt\` 665 B / LF 10 / CRLF 0 / 口径B 10 / \`8D3F06B031440EA42958CBCB131F31C439C18C8954E6160BC056B553FEEF8AC4\`）。

全部 mutant：\`CRLF=0\`、末字节 \`0x0A\` ⇒ 口径A = 口径B = LF。

| mutant 文件 | bytes | LF/口径B | CRLF | mutant sha256 | 主树 bytes | 主树 sha256 | 唯一差异（相对当前 body） |
|---|---:|---:|---:|---|---:|---|---|
${tbl}

**变异体运行证据**：\`TL_MUTANT9.out.txt\`（496 B / LF 12 / \`A84C6D64…26A2\`），其中 2 行 \`WHICH\` 指向 \`\\\\?\\F:\\…\\.tmp\\elfun_mutants\\{acot,asecd}.m\` 证明前置生效；运行后用 \`bytes+sha256\` 复核主树 9 个 \`.m\` 与 §6 逐字一致（未被污染）。

### §9.5 \`ML_PRIMS\` 与 \`TL_PRIMS\` 的行数 / 行尾口径（D3 口径写死）

| 文件 | bytes | LF | CRLF | 末字节 | 非空记录行 | 行尾风格 |
|---|---:|---:|---:|---|---:|---|
| \`probes/ML_PRIMS.out.txt\` | 1,151 | 30 | 30 | \`0x0A\` | **30**（\`p01\`…\`p30\`） | **CRLF**（MATLAB 文本模式） |
| \`probes/TL_PRIMS.out.txt\` | 844 | 31 | 0 | \`0x0A\` | **31**（\`p01\`…\`p30\` + 1 行运行期 \`[VM 1226.0 ms]\`） | **LF** |

两侧都**带末尾换行**（末字节 \`0x0A\`）。**记录数差 1 行不是丢字段**，是 TL 运行期的 \`[VM n ms]\` 计时行；**行尾风格不同**（一侧 CRLF、一侧 LF）。

⇒ **跨这两个文件只比对归一化后的字段值**（\`pNN\` 标签 + \`RE=\`/\`IM=\` 数值，比对前剔除 \`[VM …]\` 行），**不比原始字节**；直接逐字节比对会把行尾差异误判成值差异。本报告所有"两侧逐位一致"的措辞均指**归一化字段值**。
`;

s = s.trimEnd() + "\n" + S;
fs.writeFileSync(P, s, "utf8");
console.log("bytes=" + Buffer.byteLength(s));
