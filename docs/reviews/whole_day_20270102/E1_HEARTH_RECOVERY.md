# E1 - Raw cargo hearth recovery (F08)

Base 15fe91c5a771b25e215374a095a671eb21c231e8. Runtime candidate 29230e28002399359cb352761de6579424a789f4; final test-only 3efe3eecfd8107749de14fb0fb3cb6c7f2a6cb70.

CONDITIONAL GO for opt-in same-site raw station recovery under --whole-day-hearth-recovery-review and existing processing flags. No reserve policy, price, source, faction ownership, save version or live campaign default changes. Raw station claim stays unprocessed and unpaid when no nearby owned hearth or usable prep/cook location exists. Local replacement farther than 9m requires re-opening the same RAW claim and physically carrying it again; never move the prop by fiat. Nav/hearth changes invalidate cached sites. Player-only warning uses existing log, retry invalid spot after bounded delay.

80/80 selected native assertions: 21 warm actual destruction/rebuild/blocked ring/clear; 10 held native save; 21 cold held Continue then same recovery; 14 + 14 original station Continue with flag on/off. Each exit0, stderr empty. Original live harvested deer raw payload 22.5 Food, 7.5 hide, 5 bone; exact same source and claim, pickup and carry to actual replacement, blocked prep/spit uncredited, one physical delivery. Terminal reopen and repeat deposit rejected. Inspected held carcass screenshot (review caption, not native HUD proof).

On01 failed obstruction assertion because 4m fixture left valid alternative cooking positions; native fire-loss recovery and exact delivery passed. Re-ran after actual raw prep with 12m real navigation footprint; confirmed blocked cells and hold; all checks pass. No hidden production credit. Held further cases: two-carrier dropped load, missing hearth during actual carried phase, multi-site, true wall/physical enclosure, food reserve policy/blocked meal UI integration. Keep F09 carrier route and F07 reserve policy separate.

## Native receipts
- dayreview-e1hearth-on02: console SHA-256 8DCDC31FFA29CF9EFCD8FBAF32CED53FCCF10E956F7645A2F3F13E62A3E1042E; command SHA-256 361226ED0DA673F5FA21E835F577644278B2211D1DEAE3F1F72926E2EB763DFC
- earthroothunt_dayreview-e1held03: console SHA-256 5C1B7C4C7AC0DF7456F52031D677FE1A8E4C6DD7E35E7494CDF28471D38D6F14; command SHA-256 F422F27065810FB1BA52DC2D29A4FEB1EF0839D6D44D3D15BA515EACD7DF6C66
- dayreview-e1hearth-cold03: console SHA-256 FC2F613E69ED9D52BDAD0A2B0A3BF13A1F86587F66E604C25988093D71D0107A; command SHA-256 DD6E2FA0E9AE922F2E9E3E158D26C83E4E07F137A1DAE468B269FC11F9C21884
- dayreview-e1hearth-prior-on03: console SHA-256 283766CA8BE0B80A57BB7CF8D987E7E440426DC353B152C987FE3E2E3ABC8ECB; command SHA-256 1E4B503A2E81B6DE4F077E214F20DCFC2BDE6825263ADBF40926AC7CF6579952
- dayreview-e1hearth-prior-off03: console SHA-256 74084C567996487AA99502AC553561A3D8C4DE510F3F9172C208D7660E7D68F2; command SHA-256 CEBF15AB4ED0A9186548187E9CA27CFE9891D5D8A6ACC7E649F8A1924DDEC665
