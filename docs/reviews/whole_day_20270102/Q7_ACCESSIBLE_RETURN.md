# Q7 - Modal radar range and stable party inspection return (F34)

Base 343d31ba4cb688818b8b7b17d23909f6d0023240. Final runtime/test revision 7140f1035be527dbef64027f2650e93b5c7cc22d.

CONDITIONAL GO --whole-day-accessible-return-review. Map-contained focusable radar range uses exact native range preference action, not map zoom/route, standard Tab within map (Escape exits; other remapped drawer bind unchanged). Existing live radar button never gains keyboard focus. Party-origin inspector Back and Escape restore stable member ID/action/scroll; if member has returned or died, focus falls safely to Close. No implicit return on unrelated modal close, no gameplay/save/control authority changes. Actual visual screenshot reviewed and shorter centered Back with explanatory tooltip replaced wider initial header.

83/83 selected rendered assertions across four passing native cases: normal P1/P3/P4 23, P1-only default 23, normal flag-off P4 11, normal P4 with death 26. Actual Tab traversal to radar and Enter changes range only, focus stays, 1280x720 large UI bounds, real member ID keyboard selection, Back/2 Esc, native home removal and permanent death (direct native death entry point in QA, no damage changes), fallback never selects another person, legacy close stays unchanged. Physical controller-only navigation/remap/reconnect remain held. No gear issuance or live damage tested in this batch. Before/after actual map/inspector screenshots inspected, existing map fog not modified.

## Receipts

- dayreview-q7access-on02: console SHA256 8B32CD7A40CF1DE06EBF40DBB78ED0D98B6E5CF84C40729E3052E06DF530D3E1, command SHA256 EC9A14899747DBCB36B23CC0A00F4DF14849A83262D7721369A0E5F1C5E3CF87
- dayreview-q7access-p1on02: console SHA256 7ACB382985099CCFE1E02492C2FE0EFF5418A4F382DF61703E39672D72D30473, command SHA256 AE7511ABF6F11334FD234D678FA73D07A4FCF99104C6B858121ECDC99F8FFFBC
- dayreview-q7access-off02: console SHA256 EEE6441CD4BB5ABFA749F628296E42C83B3E101345F28502616BEEB3F672FCC5, command SHA256 222CD236DF073BA66CA079C48948FF42C9C10C1DAE7EC19EB12B9EAF075ACA7A
- dayreview-q7access-death01: console SHA256 7F3C086E87B71FEA768E3A8ADE579C095A69072D78F5EEDF2942CD499EA7795A, command SHA256 C5C6207DE307C29A736AE981F0488C5AD9E1769985E45B9870F3BE1ABFEB5634
