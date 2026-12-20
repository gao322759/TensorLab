patch/ authority map (read this before using any file in this directory)
=====================================================================

AUTHORITATIVE (future in-tree content, derived from the reverted baseline by _stage_build.ps1):
  stage\warning.rs   58,968 B / LF 1609 / CR 0 / 839135C528AE84AE6ECFBD968B086A10A609707996050221A3480B5E240A27C3
  stage\mod.rs          212 B / LF    9 / CR 0 / 5E2F0C1665E6694FE06F7910E252B799BD11ECC9F282CB03EA4CA6F36DA6B45C
  stage\lastwarn.rs   7,670 B / LF  209 / CR 0 / 1ACA293652D15F2E92AA1BEAB7C6F814EE99B349E6619C1375FF5BC34F27FB23

AUTHORITATIVE AFTER LANDING (regenerated 2026-12-11 05:33 by _regen_diff_v2.ps1; this file wins):
  diagnostics.diff   10,407 B / LF 263 / CR 0 / 5F68F4F498D7D9E04FA2045DAEFEC38E56A57ECCDE3B81DC074BA426C755F638
                     = the three landed files (mod.rs, warning.rs, lastwarn.rs as a new file);
                     git apply --check = OK against a throwaway repo built from HEAD.

SUPERSEDED (historical, do not reproduce from these):
  diagnostics.superseded-0330.diff  the PRE-LANDING 2,340 B snapshot (03:30, two-file diff without
                     lastwarn.rs). SUPERSEDED-BY: regenerated diagnostics.diff (after landing).
  lastwarn.rs.new    PRE-LANDING copy of lastwarn.rs (7,663 B / D7989DD5...). SUPERSEDED-BY:
                     stage\lastwarn.rs (7,670 B, differs by build_runtime_error(message.into())).

WHY TWO VERSIONS DIFFER: 59,015 B (03:20 in-tree) vs 58,968 B (stage) = the 47 B delta is the
build_runtime_error(message.into()) hardening; both are otherwise the same two edits.
