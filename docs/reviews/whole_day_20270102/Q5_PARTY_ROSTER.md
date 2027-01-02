# Q5 - Personal party visibility independent of equipment (F39)

Base 2024fe09a0e4a7d8f23320f493f5a8fd9c26644d. Runtime e280c53301f8db03bb9122a5ec10d992ee6d1c30. Final test-only revision 72f60c9ce316aa834f65b0780402a2a2552c1008.

CONDITIONAL GO: opt-in --whole-day-party-roster-review under P1. Empty roster hidden; ordinary personal party can be inspected without enabling equipment issuing. Native roster IDs drive the exact inspected person; existing P4 equipment and P3 tactics individually gated. Protected story companion retains the established inspection restriction. No stock, movement, party membership, story or save authority changed.

140/140 selected Godot assertions from six passing lanes: P1 normal 26, P1+P2 default 26, P1+P3 normal 26, P1+P3+P4 normal flag on 27 and off 27, P1 opt-in off 8. Each uses the same runtime; later test-only revisions split travel from scheduled HUD refresh. Three actual invited residents, visible compact party strip, keyboard third member, existing equipment/tactics gates, native POV and 1280x720 large UI bounds, empty/native return and native save. Inspected actual 1600x900 roster screenshot; third row scrolls. Custom-battle predicate temporarily staged/restored, not actual arena scene transition. P2 lane uses three ordinary members with P2 flag, not an actual protected opening rescue. Controller-only navigation, cold load, explicit story handoff remain for wider qualification.

Earlier P1 compile failure due to premature autoload preload and 24/25 with attempted camera change while modal was open (HUD not active) were verifier defects. Earlier P4 flag-on twice 25/26: roster membership was empty, but combined strip check happened before 0.35s periodic HUD refresh; final split checks prove travel followed by bounded 0.8s real refresh. Both flag-on and P4-only matched passes, no runtime change or hidden failed assertions. No default activation.

## Receipts
- dayreview-q5roster-p1on03: console SHA-256 F67AA060BD083B3EE478B402714FFB5256D1EACC4C4D32D26AFB793B8B423493; command SHA-256 DAA5216AE2E7E50403FB4252A3858C44CE9679CC4D90A5AAFEA181CA9E6E5CB4
- dayreview-q5roster-p2on01: console SHA-256 AEF6CCE9C726F1C286A1E8398C9139DF85A9AEC14318511870FE1B085B25CED1; command SHA-256 33CEF64AA4CE55A976DAC004018DF27BC736AED6A5601C52213687EBAB3F12EC
- dayreview-q5roster-p3on01: console SHA-256 9084FD5D10969DEB5E4A084E84B2E9EB60BCD3F3BEDA1F48EA73DC34E39004CE; command SHA-256 9EE3B44E443A8D19BB0D9AE91439CD7A4929D4AD613E7DBBE4E919D78B571F42
- dayreview-q5roster-p4on03: console SHA-256 3726B0CDF42E3618E7E5661F5158FCAE8707CB624645381DAE67332A6955BEF7; command SHA-256 8D3F87D5D5470897374FF4113D56051739838427EAA11920E6FDE6687C7E0B64
- dayreview-q5roster-p4off03: console SHA-256 D20D2BAD3DBF0554DEEC108FF18FC4EAB1A2D484D5438588E6D95D8C3B4AC4BD; command SHA-256 A8D9A60356FC3E781D3E9040FFEFABBD66251E58360F8BD4E52281AD1199E030
- dayreview-q5roster-off01: console SHA-256 AEE42BDC99031586B039876DF35B76A5D43573063A148550FDB8EAE2C29BCEEF; command SHA-256 D5CD74065BAE978AF3ECDEF964332A5C43813FCA8308B7C98058B36FD9203E45
