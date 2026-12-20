# 通道归属表（绝对 offset 为流内 0-based 字节偏移；grep 视图仅辅助，hex 为权威）

| probe | side | exit | 流 | bytes | LF | CRLF | endsLF | masked_sha256 | sha256 |
|---|---|---:|---|---:|---:|---:|---|---|---|---|
| P3 | TL_PRE | 0 | stdout | 19 | 1 | 0 | Y | （未发生屏蔽） | D8463E4E6D1981CC09B33F6C825B31316CBE97980E11E0D3E634220700209FBE |
| P3 | TL_PRE | 0 | stderr | 32 | 2 | 0 | Y | 12D548F74266A13D781518B02721785BC00AE17EEA97F4AA971616FD56F3118C | A8153DFF2C1E3215D64EF50BC5BBF66D9D47985757A3A6308246BE89AE40C8A2 |
| P3 | TL_POST | 0 | stdout | 19 | 1 | 0 | Y | （未发生屏蔽） | D8463E4E6D1981CC09B33F6C825B31316CBE97980E11E0D3E634220700209FBE |
| P3 | TL_POST | 0 | stderr | 32 | 2 | 0 | Y | 12D548F74266A13D781518B02721785BC00AE17EEA97F4AA971616FD56F3118C | AF24147CECA4E927E8F6CD251E1BAF9BE84088F41CF1E52EE47E29E66C76F681 |
| P3 | ML | 0 | stdout | 83 | 3 | 3 | Y | （未发生屏蔽） | 084AA96492770450FF8FDE815DA6DBECDDDA5500856E012F44989A0EBEADC9E0 |
| P3 | ML | 0 | stderr | 0 | 0 | 0 | N | （未发生屏蔽） | E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855 |
| P1 | TL_PRE | 0 | stdout | 23 | 2 | 0 | Y | （未发生屏蔽） | AE5CF2F0595F5CDC16F62A5E4EBAB5B0FB21AE17EEC57E93523844B92F15137C |
| P1 | TL_PRE | 0 | stderr | 33 | 2 | 0 | Y | 12D548F74266A13D781518B02721785BC00AE17EEA97F4AA971616FD56F3118C | E9AADFEDF7393EDFEF5409E036FC38D236826B04D1E4FF5BD0A33FA41C0B14C6 |
| P1 | TL_POST | 0 | stdout | 22 | 1 | 0 | Y | （未发生屏蔽） | E365D91338937713E21F82142DAE301B93FD360066138AFB14E1767BBBEA867E |
| P1 | TL_POST | 0 | stderr | 33 | 2 | 0 | Y | 12D548F74266A13D781518B02721785BC00AE17EEA97F4AA971616FD56F3118C | 83630CD7213BB1D99FC552142C55335442D5FC7241742B69F971CDA6382A4297 |
| P1 | ML | 0 | stdout | 86 | 3 | 3 | Y | （未发生屏蔽） | 93401DD071AC62329BFB06A3C51738E487124B41228E7257FCD3C908F1A9D6BD |
| P1 | ML | 0 | stderr | 0 | 0 | 0 | N | （未发生屏蔽） | E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855 |
| P2 | TL_PRE | 0 | stdout | 23 | 2 | 0 | Y | （未发生屏蔽） | AE5CF2F0595F5CDC16F62A5E4EBAB5B0FB21AE17EEC57E93523844B92F15137C |
| P2 | TL_PRE | 0 | stderr | 32 | 2 | 0 | Y | 12D548F74266A13D781518B02721785BC00AE17EEA97F4AA971616FD56F3118C | 7C10EF78938024824AE4546688CDFFFF655CBFAA83686FA93FF147D185232E17 |
| P2 | TL_POST | 0 | stdout | 23 | 2 | 0 | Y | （未发生屏蔽） | AE5CF2F0595F5CDC16F62A5E4EBAB5B0FB21AE17EEC57E93523844B92F15137C |
| P2 | TL_POST | 0 | stderr | 32 | 2 | 0 | Y | 12D548F74266A13D781518B02721785BC00AE17EEA97F4AA971616FD56F3118C | EDC324FA7B8160C3B68760FA8D0DE2F18403032414EFAFD070D89B9BBA664436 |
| P2 | ML | 0 | stdout | 88 | 4 | 4 | Y | （未发生屏蔽） | BBA88B1B2295A1F9785B6DCE37103F87738D76F1BF7C0760E156A08BF45AE8A3 |
| P2 | ML | 0 | stderr | 0 | 0 | 0 | N | （未发生屏蔽） | E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855 |
| P4 | TL_PRE | 0 | stdout | 8 | 2 | 0 | Y | （未发生屏蔽） | 4A73850FDE34AAD40FF8649B93A66523A5FE744357A3931CAEA0F10609D0D930 |
| P4 | TL_PRE | 0 | stderr | 13 | 1 | 0 | Y | 4709759DB4BDB44C6B36C5C8193D0FC10F990E6FC6894C7DB03582E48C1E02AC | A431A6DD5642430BEA26CDA6EE9B5CE3D586869F1DC5FAC5CCAB00F5E3554896 |
| P4 | TL_POST | 0 | stdout | 6 | 0 | 0 | N | （未发生屏蔽） | 94C1DC2F3087F8BDAB990BDA40608B0E51606354ECEA4B052C409A5004DC8128 |
| P4 | TL_POST | 0 | stderr | 13 | 1 | 0 | Y | 4709759DB4BDB44C6B36C5C8193D0FC10F990E6FC6894C7DB03582E48C1E02AC | 0172A413460D81D8FE528469724960EAC357195838891E87C6673C3ACA1EB2FF |
| P4 | ML | 0 | stdout | 6 | 0 | 0 | N | （未发生屏蔽） | 94C1DC2F3087F8BDAB990BDA40608B0E51606354ECEA4B052C409A5004DC8128 |
| P4 | ML | 0 | stderr | 0 | 0 | 0 | N | （未发生屏蔽） | E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855 |
| P5 | TL_PRE | 0 | stdout | 6 | 2 | 0 | Y | （未发生屏蔽） | E6A4200260628612333DD8922723EF26E678CB6CEE82AC9476CB41C6FE655D80 |
| P5 | TL_PRE | 0 | stderr | 14 | 1 | 0 | Y | 4709759DB4BDB44C6B36C5C8193D0FC10F990E6FC6894C7DB03582E48C1E02AC | D5BE85FF819A28B07DFF2D242DC097A08B6976F64E3AA49BD4807A67B8571DD7 |
| P5 | TL_POST | 0 | stdout | 5 | 1 | 0 | Y | （未发生屏蔽） | 080A0558780B37B592A343AB3FAC6759DBFF233588B4623292832A637E698EB0 |
| P5 | TL_POST | 0 | stderr | 14 | 1 | 0 | Y | 4709759DB4BDB44C6B36C5C8193D0FC10F990E6FC6894C7DB03582E48C1E02AC | 5AF00137DA249CD3698C7F92BBE27047732F1F64FD5525937DC71ED68EC3EC22 |
| P5 | ML | 0 | stdout | 6 | 1 | 1 | Y | （未发生屏蔽） | 80360542ED3EC225639BF826444CB841E879BF169DE27C948C8D94B7059E0F41 |
| P5 | ML | 0 | stderr | 0 | 0 | 0 | N | （未发生屏蔽） | E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855 |
| P6 | TL_PRE | 1 | stdout | 4 | 1 | 0 | Y | （未发生屏蔽） | FE3209D6D4F51935B391288A43DF48D9DDECE1A992597AE53387CA16611A9179 |
| P6 | TL_PRE | 1 | stderr | 56 | 3 | 0 | Y | 75BB3B611995C86F58D0B2B7BAE00DF1CF896AC097472B6643FDED86DCF2AE7E | FFA42F1838BD225B8F04734A5E6ED2DD40015C633DE724CE65D608CB56C0E99C |
| P6 | TL_POST | 1 | stdout | 3 | 0 | 0 | N | （未发生屏蔽） | C22FEA5D7428E5CF47EF6354C97C9223C95D6DCDC3E0D2300FF79056B1FF3D85 |
| P6 | TL_POST | 1 | stderr | 56 | 3 | 0 | Y | 75BB3B611995C86F58D0B2B7BAE00DF1CF896AC097472B6643FDED86DCF2AE7E | FA64014621A710979019DD25701521CC0094C79FC9E3E8ECC43DD1D8F5483160 |
| P6 | ML | 1 | stdout | 3 | 0 | 0 | N | （未发生屏蔽） | C22FEA5D7428E5CF47EF6354C97C9223C95D6DCDC3E0D2300FF79056B1FF3D85 |
| P6 | ML | 1 | stderr | 157 | 7 | 7 | Y | （未发生屏蔽） | 94A75AA3A99F295826A89DF124158C2E0B4881DF5BBE7EAEA27C2C8DF73DE111 |
| P7 | TL_PRE | 0 | stdout | 27 | 3 | 0 | Y | （未发生屏蔽） | 65022370C0B9EC7D2B3ECA1BE1A6BD80685592EA3D5B0AFF88D78B2E33FB5004 |
| P7 | TL_PRE | 0 | stderr | 32 | 2 | 0 | Y | 12D548F74266A13D781518B02721785BC00AE17EEA97F4AA971616FD56F3118C | 86D21C9FFDD98ED2216FCAC54F1A5BE2158A1C65C4D7F7F2037BCE9CD0D447F0 |
| P7 | TL_POST | 0 | stdout | 25 | 1 | 0 | N | （未发生屏蔽） | B349DE195A2DB4678B1027E8FF7774BC05C76BBE8820D58E7D6C3F71634CCF49 |
| P7 | TL_POST | 0 | stderr | 32 | 2 | 0 | Y | 12D548F74266A13D781518B02721785BC00AE17EEA97F4AA971616FD56F3118C | 139D0202DE760A3BE9FE76CA80AFAEBC5C1A539642906CC5FD1783A4A96E8B31 |
| P7 | ML | 0 | stdout | 89 | 3 | 3 | N | （未发生屏蔽） | 861E53ED55E6FE3A7D74FCA87D88272168CB2BF5ED4E9826B9CDA94259AA889C |
| P7 | ML | 0 | stderr | 0 | 0 | 0 | N | （未发生屏蔽） | E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855 |

## 逐 token 落位（流 + 起始绝对 offset，多命中逐个列）

| probe | side | token | 命中位置 |
|---|---|---|---|
| P3 | TL_PRE | `Warning:` | stdout@0, stderr@0 |
| P3 | TL_PRE | `[VM` | stderr@19 |
| P3 | TL_POST | `Warning:` | stdout@0, stderr@0 |
| P3 | TL_POST | `[VM` | stderr@19 |
| P3 | ML | `警告` | stdout@2 |
| P1 | TL_PRE | `a=1` | stdout@0 |
| P1 | TL_PRE | `Warning:` | stdout@4, stderr@0 |
| P1 | TL_PRE | `[VM` | stderr@19 |
| P1 | TL_POST | `a=1` | stdout@0 |
| P1 | TL_POST | `Warning:` | stdout@3, stderr@0 |
| P1 | TL_POST | `[VM` | stderr@19 |
| P1 | ML | `a=1` | stdout@0 |
| P1 | ML | `警告` | stdout@5 |
| P2 | TL_PRE | `a=1` | stdout@0 |
| P2 | TL_PRE | `Warning:` | stdout@4, stderr@0 |
| P2 | TL_PRE | `[VM` | stderr@19 |
| P2 | TL_POST | `a=1` | stdout@0 |
| P2 | TL_POST | `Warning:` | stdout@4, stderr@0 |
| P2 | TL_POST | `[VM` | stderr@19 |
| P2 | ML | `a=1` | stdout@0 |
| P2 | ML | `警告` | stdout@7 |
| P4 | TL_PRE | `a=1` | stdout@0 |
| P4 | TL_PRE | `b=2` | stdout@4 |
| P4 | TL_PRE | `[VM` | stderr@0 |
| P4 | TL_POST | `a=1` | stdout@0 |
| P4 | TL_POST | `b=2` | stdout@3 |
| P4 | TL_POST | `[VM` | stderr@0 |
| P4 | ML | `a=1` | stdout@0 |
| P4 | ML | `b=2` | stdout@3 |
| P5 | TL_PRE | `a=1` | stdout@0 |
| P5 | TL_PRE | `[VM` | stderr@0 |
| P5 | TL_PRE | `x` | stdout@4 |
| P5 | TL_POST | `a=1` | stdout@0 |
| P5 | TL_POST | `[VM` | stderr@0 |
| P5 | TL_POST | `x` | stdout@3 |
| P5 | ML | `a=1` | stdout@0 |
| P5 | ML | `x` | stdout@3 |
| P6 | TL_PRE | `a=1` | stdout@0 |
| P6 | TL_PRE | `[VM` | stderr@21 |
| P6 | TL_POST | `a=1` | stdout@0 |
| P6 | TL_POST | `[VM` | stderr@21 |
| P6 | ML | `a=1` | stdout@0 |
| P7 | TL_PRE | `a=1` | stdout@0 |
| P7 | TL_PRE | `c=3` | stdout@23 |
| P7 | TL_PRE | `Warning:` | stdout@4, stderr@0 |
| P7 | TL_PRE | `[VM` | stderr@19 |
| P7 | TL_POST | `a=1` | stdout@0 |
| P7 | TL_POST | `c=3` | stdout@22 |
| P7 | TL_POST | `Warning:` | stdout@3, stderr@0 |
| P7 | TL_POST | `[VM` | stderr@19 |
| P7 | ML | `a=1` | stdout@0 |
| P7 | ML | `c=3` | stdout@86 |
| P7 | ML | `警告` | stdout@5 |

## 原始字节（latin1 视图，控制字符已转义；MATLAB 侧汉字见 utf8 视图）

| probe | side | 流 | visible |
|---|---|---|---|
| P3 | TL_PRE | stdout | `Warning: warn_here\n` |
| P3 | TL_PRE | stderr | `Warning: warn_here\n[VM 24.0 ms]\n` |
| P3 | TL_POST | stdout | `Warning: warn_here\n` |
| P3 | TL_POST | stderr | `Warning: warn_here\n[VM 31.0 ms]\n` |
| P3 | ML | stdout | `[\x08警告: warn_here]\x08 \r\n[\x08> 位置：P3 (第 1 行)\r\n位置: run (第 100 行)]\x08 \r\n` |
| P3 | ML | stderr | `` |
| P1 | TL_PRE | stdout | `a=1\nWarning: warn_here\n` |
| P1 | TL_PRE | stderr | `Warning: warn_here\n[VM 335.0 ms]\n` |
| P1 | TL_POST | stdout | `a=1Warning: warn_here\n` |
| P1 | TL_POST | stderr | `Warning: warn_here\n[VM 505.0 ms]\n` |
| P1 | ML | stdout | `a=1[\x08警告: warn_here]\x08 \r\n[\x08> 位置：P1 (第 1 行)\r\n位置: run (第 100 行)]\x08 \r\n` |
| P1 | ML | stderr | `` |
| P2 | TL_PRE | stdout | `a=1\nWarning: warn_here\n` |
| P2 | TL_PRE | stderr | `Warning: warn_here\n[VM 45.0 ms]\n` |
| P2 | TL_POST | stdout | `a=1\nWarning: warn_here\n` |
| P2 | TL_POST | stderr | `Warning: warn_here\n[VM 25.0 ms]\n` |
| P2 | ML | stdout | `a=1\r\n[\x08警告: warn_here]\x08 \r\n[\x08> 位置：P2 (第 1 行)\r\n位置: run (第 100 行)]\x08 \r\n` |
| P2 | ML | stderr | `` |
| P4 | TL_PRE | stdout | `a=1\nb=2\n` |
| P4 | TL_PRE | stderr | `[VM 24.0 ms]\n` |
| P4 | TL_POST | stdout | `a=1b=2` |
| P4 | TL_POST | stderr | `[VM 27.0 ms]\n` |
| P4 | ML | stdout | `a=1b=2` |
| P4 | ML | stderr | `` |
| P5 | TL_PRE | stdout | `a=1\nx\n` |
| P5 | TL_PRE | stderr | `[VM 357.0 ms]\n` |
| P5 | TL_POST | stdout | `a=1x\n` |
| P5 | TL_POST | stderr | `[VM 339.0 ms]\n` |
| P5 | ML | stdout | `a=1x\r\n` |
| P5 | ML | stderr | `` |
| P6 | TL_PRE | stdout | `a=1\n` |
| P6 | TL_PRE | stderr | `Error (line 1): boom\n[VM 136.0 ms]\nError (line 1): boom\n` |
| P6 | TL_POST | stdout | `a=1` |
| P6 | TL_POST | stderr | `Error (line 1): boom\n[VM 379.0 ms]\nError (line 1): boom\n` |
| P6 | ML | stdout | `a=1` |
| P6 | ML | stderr | `{\x08错误使用 P6 (第 1 行)\r\nboom\r\n\r\n出错 run (第 100 行)\r\nevalin('caller', strcat(scriptStem, ';'));\r\n^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^\r\n}\x08 \r\n` |
| P7 | TL_PRE | stdout | `a=1\nWarning: warn_here\nc=3\n` |
| P7 | TL_PRE | stderr | `Warning: warn_here\n[VM 18.0 ms]\n` |
| P7 | TL_POST | stdout | `a=1Warning: warn_here\nc=3` |
| P7 | TL_POST | stderr | `Warning: warn_here\n[VM 20.0 ms]\n` |
| P7 | ML | stdout | `a=1[\x08警告: warn_here]\x08 \r\n[\x08> 位置：P7 (第 1 行)\r\n位置: run (第 100 行)]\x08 \r\nc=3` |
| P7 | ML | stderr | `` |

## 计时 token 屏蔽情况：**已发生屏蔽**（`[VM <num> ms]` 每次运行不同，跨运行比 sha 必须用 masked_sha256）
