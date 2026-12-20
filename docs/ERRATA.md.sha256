{
  "file": "docs/ERRATA.md",
  "kind": "live-ledger (活台账)",
  "note": "本文件为活台账，整体 sha 按 E-005 判据属『甲档』——不可引；引用请到 E-00X 条目。本旁挂文件（.sha256）同样是活对象、同属甲档，其自身 sha 亦不可引。旁挂只作『当前快照』+『纯追加基线』+『锚点清单』+『验证记录』，且不记录旁挂自身 sha。",
  "status": "CURRENT",
  "supersededBy": null,
  "currentSnapshot": {
    "bytes": 18215,
    "lf": 186,
    "cr": 0,
    "sha256": "7F01F80ED05AE9C21B0D590B2C0FC6E563E470D8F05960D8B11B9100ADB3BFB6",
    "collectedAt": "2026-12-09T06:32:00+08:00",
    "containsEntries": ["E-001", "E-002", "E-003", "E-004", "E-005", "E-006"],
    "tier": "甲（无可引锚点，不可引；可引等价物见 anchorRegistry 的 A4）"
  },
  "ledgerFreeze": {
    "frozenAt": "2026-12-09T06:38:00+08:00",
    "ruling": "Leader 06:38：`ERRATA.md` 冻结在当前版（18,215 B / 口径B行数 186 / 7F01F80E…BFB6），无新的必须现在落地的判据不得再追加。",
    "reason": "每追加一次，锚链多一环、旁挂多一份；本轮它承载的纪律已够用。",
    "howToResume": "若将来确需追加：沿用 E-006 三值判据 + 先归档再报 + registry append-only + platform 外部快照，四件齐了才追加。"
  },
  "disciplineNotes": [
    {
      "id": "N1",
      "title": "证据排序：内容级证明 > mtime",
      "text": "mtime 可被任意设置，也可被 copy 保留，故时间差只能作旁证。A3 之所以从自报级升为有锚，主证据是内容级证明：`A3_contains_E006_title=false` + `A4.startsWith(A3)=true`。报告一律按『内容证明为主、mtime 为辅』排序。",
      "ruledBy": "Leader 06:38"
    },
    {
      "id": "N2",
      "title": "消息里写 sha 的硬规则",
      "text": "消息中出现的 sha 必须与该条消息里的 bytes **出自同一遍读取**，且**直接粘贴、不手打、不回抄**；跨消息引用某 sha 时，若该值来自更早的消息而非当场复算，**必须注明「引自 <时刻> 消息，未当场复算」**。理由：文件侧正确、消息侧抄错这种错误，**复算抓不住**（因为文件没错），只能靠书写纪律。",
      "ruledBy": "Leader 06:38（由本轮一次消息侧抄错引出的方法论）"
    },
    {
      "id": "N3",
      "title": "归档标准形态（批准）",
      "text": "`copy` 归档与 `append` 追加在**同一条命令内先后执行**，使『归档件』必然是写入前/后的真实全文，而非事后补建。A4 即按此形态产出，Leader 批准为后续标准。",
      "ruledBy": "Leader 06:38"
    }
  ],
  "appendBaseline": {
    "path": ".tmp/archive/ERRATA_baseline_20261209T0632_after_E006.md",
    "bytes": 18215,
    "sha256": "7F01F80ED05AE9C21B0D590B2C0FC6E563E470D8F05960D8B11B9100ADB3BFB6",
    "verifier": ".tmp/verify_append_v2.cjs",
    "usage": "node .tmp\\verify_append_v2.cjs <baseline> docs\\ERRATA.md <payload>  ⇒ 期望 PREFIX_IDENTICAL=true 且 StartsWith=true 且 ADDED_EQ=true 且 TAIL_EQ_PAYLOAD=true 且 APPEND_VERIFIED=true（全部按字节）",
    "olderVerifier": ".tmp/verify_prefix.cjs（只出 PREFIX_IDENTICAL，按 E-006 已不足，保留仅作快速自检）",
    "establishedAt": "2026-12-09T06:32:00+08:00",
    "appliesTo": "下一次追加（E-007 及以后）必须保持本基线 18,215 字节前缀不变"
  },
  "anchorRegistry": {
    "appendOnly": true,
    "appendOnlyNote": "本条目的 anchors 数组**纯追加**：既有条目 A1/A2/A3 的 path/bytes/sha256 一经登记永不修改（本轮仅新增 A4，未改旧条）。外部第三方快照用于发现『副本与 registry 被同一人同时改』这类自洽篡改。",
    "purpose": "锚点登记，使『第三方可复算』可执行。本表即 E-005 的『物理留档』清单。",
    "registryOwnerSnapshot": {
      "requestedBy": "platform-eng-lead 06:29（外部锚，不占本台账）",
      "policy": "每次追加后由 platform 取本文件一份快照存入其 raw\\；若副本与 registry 被同时改写，两版 registry 不一致即暴露",
      "status": "DONE —— platform 06:36:41.034 已取外部快照：docs\\review\\2026-12-09-final-regate\\raw\\anchorRegistry_snapshot_20261209T0636.md（12,451 B 按字节 / 3722E43BB1ED3C675C89F7AA1DA80DB976796C2731433119D1922817B97B9920）。该快照锚住本文件 06:34 版，且**早于我方 06:38 的取用请求** ⇒ 属其独立完成，非照抄我给的数。"
    },
    "registrySnapshotOf": {
      "path": "docs/ERRATA.md.sha256",
      "note": "本文件第 2 版（含 A4 与 E-006 记录）· 按字节 · 取用时刻 2026-12-09T06:34:00+08:00",
      "bytes": 12451,
      "sha256": "3722E43BB1ED3C675C89F7AA1DA80DB976796C2731433119D1922817B97B9920",
      "anchor": "引上列三元组必须同时带：platform 外部快照 docs\\review\\2026-12-09-final-regate\\raw\\anchorRegistry_snapshot_20261209T0636.md + 时刻 2026-12-09T06:36:41.034。不带锚点即为『未锚定留档』，按 E-005 不可引。",
      "selfReferenceCaveat": "按 R2，本文件不能记录『自身当前』sha（写入即改变）。上列三元组描述的是 06:34 那一版；本文件此后已变更（ledgerFreeze / disciplineNotes / externalVerification / 本段两处状态回填）⇒ 其当前值必然与该值不同，这是设计意图（不一致可暴露），不得读作篡改。"
    },
    "anchors": [
      {
        "id": "A1",
        "path": ".tmp/archive/ERRATA_baseline_20261209T0605.md",
        "bytes": 9993,
        "sha256": "74DE441D7F4255DBDE2CB88D7A9156DBF02619716F2B9281496C4C2DA94730D8",
        "collectedAt": "2026-12-09T06:05:00+08:00",
        "role": "E-004 追加前的基线（当时全文）",
        "tier": "乙（基线快照；可引，须带本路径 + 时刻）",
        "recomputeCmd": "node -e \"const fs=require('fs'),c=require('crypto');const b=fs.readFileSync('.tmp/archive/ERRATA_baseline_20261209T0605.md');console.log(b.length,c.createHash('sha256').update(b).digest('hex').toUpperCase())\""
      },
      {
        "id": "A2",
        "path": ".tmp/archive/ERRATA_baseline_20261209T0611_after_E004.md",
        "bytes": 12432,
        "sha256": "7C79567FA9CEAFF3F15386E352080932BE1D266C51C764A7F9360CAA21930265",
        "collectedAt": "2026-12-09T06:11:00+08:00",
        "role": "E-004 追加后的全文（也是 E-005 追加前的基线）",
        "tier": "丙（追加后全文快照；可引，须带本路径 + 时刻）",
        "recomputeCmd": "node -e \"const fs=require('fs'),c=require('crypto');const b=fs.readFileSync('.tmp/archive/ERRATA_baseline_20261209T0611_after_E004.md');console.log(b.length,c.createHash('sha256').update(b).digest('hex').toUpperCase())\""
      },
      {
        "id": "A3",
        "path": ".tmp/archive/ERRATA_baseline_20261209T0621_after_E005.md",
        "bytes": 15976,
        "sha256": "36B3DCFB317B32E475DB655EBF978E9D644CBD26FE07D769314A3D39843949F3",
        "collectedAt": "2026-12-09T06:21:00+08:00",
        "role": "E-005 追加后的全文（也是 E-006 追加前的基线）",
        "tier": "丙（追加后全文快照；可引，须带本路径 + 时刻）",
        "recomputeCmd": "node -e \"const fs=require('fs'),c=require('crypto');const b=fs.readFileSync('.tmp/archive/ERRATA_baseline_20261209T0621_after_E005.md');console.log(b.length,c.createHash('sha256').update(b).digest('hex').toUpperCase())\""
      },
      {
        "id": "A4",
        "path": ".tmp/archive/ERRATA_baseline_20261209T0632_after_E006.md",
        "bytes": 18215,
        "sha256": "7F01F80ED05AE9C21B0D590B2C0FC6E563E470D8F05960D8B11B9100ADB3BFB6",
        "collectedAt": "2026-12-09T06:32:00+08:00",
        "role": "E-006 追加后的全文（现行基线）",
        "tier": "丙（追加后全文快照；可引，须带本路径 + 时刻）",
        "recomputeCmd": "node -e \"const fs=require('fs'),c=require('crypto');const b=fs.readFileSync('.tmp/archive/ERRATA_baseline_20261209T0632_after_E006.md');console.log(b.length,c.createHash('sha256').update(b).digest('hex').toUpperCase())\""
      }
    ],
    "caveat": "锚点位于 .tmp（可写目录）⇒『只读』不靠权限，靠『重算一致 + 外部快照』双保险：改副本必使复算失败；同时改副本与 registry 则与 platform 的 raw\\ 快照不一致。旧锚点一律保留不删——删了等于自己制造『不可复算』。"
  },
  "verifyLog": [
    {
      "at": "2026-12-09T06:06:00+08:00",
      "kind": "baseline-self-check",
      "label": "基线自校验 —— 不是追加后校验",
      "observed": {
        "baseline": "9993B/74DE441D7F4255DBDE2CB88D7A9156DBF02619716F2B9281496C4C2DA94730D8",
        "current": "9993B/74DE441D7F4255DBDE2CB88D7A9156DBF02619716F2B9281496C4C2DA94730D8",
        "result": "PREFIX_IDENTICAL=true"
      },
      "whatItProves": "验证器可跑、基线可读、当前文件与基线逐字节相同 —— 即**此刻尚未发生任何追加**。",
      "whatItDoesNotProve": "**不能**被引作『纯追加已被验证过一次』。",
      "condition": {
        "leaderRuling": "Leader 06:07 裁 (a)：由 E-004 的追加段落自带区分，不重设基线。",
        "mustAppear": "E-004 追加段落的**第一段**必须逐字包含：`本次为追加后校验；上一次 verifyLog[0] 为基线自校验，不得引作追加已验证据。`",
        "status": "FULFILLED —— 06:11 由 E-004 第一段逐字兑现"
      }
    },
    {
      "at": "2026-12-09T06:11:00+08:00",
      "kind": "post-append-check",
      "label": "追加后校验（真检验）—— E-004 落地",
      "threeValues": {
        "afterBytes": 12432,
        "afterSha256": "7C79567FA9CEAFF3F15386E352080932BE1D266C51C764A7F9360CAA21930265",
        "prefixBytes_9993_sha256": "74DE441D7F4255DBDE2CB88D7A9156DBF02619716F2B9281496C4C2DA94730D8",
        "addedBytes": 2439,
        "addedSha256": "B89DDFF1EE6C1A5095AB0F3B45A665903A96E2452FA560B0CF51DB0694E04DE3"
      },
      "arithmetic": "12432 - 9993 = 2439 ✓",
      "prefixEqualsBaseline": true,
      "mustAppearCheck": "E-004 第一段逐字一致，条件已兑现",
      "conclusion": "纯追加成立：已有 9,993 字节零改动，新增 2,439 字节。",
      "note": "本记录按 E-006 之前的口径（只报 PREFIX_IDENTICAL + 三值），未含 StartsWith；不回改，后补记录按 E-006 全判据。"
    },
    {
      "at": "2026-12-09T06:21:00+08:00",
      "kind": "post-append-check",
      "label": "追加后校验（写前 + 写后各一次，均按字节）—— E-005 落地",
      "preWriteCheck": {
        "baseline": ".tmp/archive/ERRATA_baseline_20261209T0611_after_E004.md",
        "baselineBytes": 12432,
        "baselineSha256": "7C79567FA9CEAFF3F15386E352080932BE1D266C51C764A7F9360CAA21930265",
        "currentAtThatMoment": "12432B/7C79567FA9CEAFF3F15386E352080932BE1D266C51C764A7F9360CAA21930265",
        "result": "PREFIX_IDENTICAL=true（写前确认『我认的旧全文』就是磁盘上的旧全文）"
      },
      "threeValues": {
        "afterBytes": 15976,
        "afterLf": 161,
        "afterCr": 0,
        "afterSha256": "36B3DCFB317B32E475DB655EBF978E9D644CBD26FE07D769314A3D39843949F3",
        "prefixBytes_12432_sha256": "7C79567FA9CEAFF3F15386E352080932BE1D266C51C764A7F9360CAA21930265",
        "addedBytes": 3544,
        "addedSha256": "997419F83A6F5712CCABB33B1ABF70E01F2939D08927384B3A31B0C45D331E3E"
      },
      "arithmetic": "15976 - 12432 = 3544 ✓",
      "postWriteCheck": "PREFIX_IDENTICAL=true（前 12,432 B sha == A2）",
      "reverseSplitProof": "取追加后全文 subarray(0,12432) ⇒ 12,432 B / sha = 7C79567F…0265 == A2 全文 sha（按字节截断，非按码元）",
      "mustAppearCheck": "E-005 第一段逐字一致 —— 机检 true",
      "conclusion": "纯追加成立：12,432 字节零改动 + 新增 3,544 字节；写前、写后、反解三步全程按字节。",
      "note": "本记录按 E-006 之前的口径，未含 StartsWith；后补记录按 E-006 全判据执行。"
    },
    {
      "at": "2026-12-09T06:32:00+08:00",
      "kind": "post-append-check",
      "label": "追加后校验（E-006 全判据：PREFIX_IDENTICAL + StartsWith + ADDED + 尾部逐字节）—— E-006 落地",
      "preWriteCheck": {
        "baseline": ".tmp/archive/ERRATA_baseline_20261209T0621_after_E005.md",
        "baselineBytes": 15976,
        "baselineSha256": "36B3DCFB317B32E475DB655EBF978E9D644CBD26FE07D769314A3D39843949F3",
        "result": "写入前 current == baseline（PREFIX_IDENTICAL=true；此时 ADDED_EQ=false 属正确行为，因为尚未追加 —— 证明验证器不是橡皮章）"
      },
      "pre": {"bytes": 15976, "sha256": "36B3DCFB317B32E475DB655EBF978E9D644CBD26FE07D769314A3D39843949F3"},
      "post": {"bytes": 18215, "lf": 186, "cr": 0, "sha256": "7F01F80ED05AE9C21B0D590B2C0FC6E563E470D8F05960D8B11B9100ADB3BFB6"},
      "added": {"bytes": 2239, "sha256": "2B18CFC454921E10551D3385B82F8699E2AA6B6CBBA7FF58CE289BE3805B66A9"},
      "checks": {
        "PREFIX_IDENTICAL": true,
        "StartsWith": true,
        "ADDED_EQ": true,
        "TAIL_EQ_PAYLOAD": true,
        "APPEND_VERIFIED": true,
        "unit": "全部按字节（Buffer.subarray / Buffer.compare），不使用 string.slice"
      },
      "reverseSplitProof": "subarray(0,15976) ⇒ 15,976 B / sha 36B3DCFB…49F3 == A3 全文 sha",
      "mustAppearCheck": "E-006 第一段逐字含 `N 与长度差均按字节；报数须注明「按字节」。只报 PREFIX_IDENTICAL 不足以构成追加后校验，必须并列 StartsWith 与 ADDED。` —— 机检 true",
      "conclusion": "纯追加成立：15,976 字节零改动 + 新增 2,239 字节；本记录为**首次按 E-006 全判据**报告的追加后校验。"
    }
  ],
  "externalVerification": {
    "purpose": "记录『非当事人独立复核』，把 A1–A4 从『我方自报级』升为『platform 复核』。按 E-005：锚点要可引须有物理留档 + 锚定；按 N1：证据以内容级为主、mtime 只作旁证。",
    "by": "platform-eng-lead",
    "messageAt": "2026-12-09T06:39:21+08:00",
    "independence": "platform 于 06:36:41.034 完成外部快照，早于我方 06:38 的取用请求；其消息明确声明『不是照你给的数抄』。我方在同一时段另按字节独立复算，两方逐位相同 ⇒ 同一对象两次独立测量一致。",
    "anchorRecheck": {
      "A1": { "bytes": 9993, "match": true },
      "A2": { "bytes": 12432, "match": true },
      "A3": { "bytes": 15976, "match": true },
      "A4": { "bytes": 18215, "match": true },
      "unit": "按字节（读文件 → Buffer → sha256），逐条与 anchorRegistry 比对"
    },
    "prefixChain": {
      "A1_to_A2": { "prefixIdentical": true, "addedBytes": 2439 },
      "A2_to_A3": { "prefixIdentical": true, "addedBytes": 3544 },
      "A3_to_A4": { "prefixIdentical": true, "addedBytes": 2239 },
      "whyStronger": "逐条比 sha 只能证明『副本与自报相符』；前缀链能证明『四份归档是同一对象的连续快照』——任一段被换都会被下一段的 StartsWith 抓出。",
      "unit": "按字节（Buffer.subarray / Buffer.compare）"
    },
    "contentLevelProofs": {
      "A4_equals_liveLedger_bytewise": true,
      "A3_contains_E006_title": false,
      "A3_contains_E005": true,
      "reading": "A3 不含 E-006 字样、且 A4.startsWith(A3) ⇒ A3 确系写 E-006 之前就存在的物理件，不是拿现文件倒推（内容证明为主，mtime 只作旁证，见 N1）"
    },
    "tierUpgrade": "A1–A4：『我方自报级』→『platform 复核』。依据 = 其独立复算逐位相同 + 前缀链 + 06:36:41 外部快照。此升级只用于『副本与自报相符』这一命题，不改写各锚自身的乙/丙档引用纪律（引 A1–A4 仍须带路径 + 时刻）。",
    "residualRisk": [
      "platform 的外部快照只锚住本文件 06:34 版；我方此后改过本文件 ⇒ 两者不一致是设计意图，不是被篡改。",
      "本文件与 .tmp 副本同域可写 ⇒ 同一人可同时改副本与本文件而自洽；真正的外部依据只有 platform 的 raw\\ 快照链，且该链每轮只增一环、不回溯验证更早版本。"
    ]
  },
  "entries": [
    "E-001 树指纹 T_ELFUN6 失效 + 可逆性验证（含口径不混引）",
    "E-002 demo :56-:57 刹车句（互引 SEG-A-RESULT.md A1.9）",
    "E-003 知识登记：R2026a stft name-value 与签名语义（含推导链）",
    "E-004 文档纪律四条（R1 规则自适性 / R2 度量信息外部化 / R3 活对象不引整体 sha / R4 基线自校验 ≠ 追加后校验）",
    "E-005 可引性判据：物理留档 + 锚定（R3 的削边与反向条）",
    "E-006 追加后校验的完整定义（PREFIX_IDENTICAL + StartsWith + ADDED，全按字节）"
  ],
  "historicalSha": {
    "policy": "按 E-005：无锚点 ⇒ 只能标『自报级·不可复算』；保留以证明『有过但不可核』，不作版本链、不作交叉校验。",
    "R1": {"bytes": 6247, "sha256": "BDF037274F1B5084929F0B239701847024CBBE5DE73EDFEB52A80FB5E5C74C60", "verifiable": false, "tier": "自报级"},
    "R2": {"bytes": 8060, "sha256": "D12CDB7ADFC5A8E1836D8D1430F5A950D5585D120813D3B6CF8E0866BEF5911A", "verifiable": false, "tier": "自报级"}
  }
}
