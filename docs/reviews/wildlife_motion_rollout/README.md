# Staged opt-in wildlife review

Starting checkpoint: a770754ee8749a0b680956fdaf4a909373bce29a. Inventory lists 160 source catalogue entries, 70 exact previously approved candidate GLB SHA receipts (four prior qualified pilots, 66 remaining), and 90 other entries with no verified current approved candidate. Do not silently activate the other 90. Each four-species or smaller family-tail batch is separate opt-in and cumulative review-only. `batch_specs.json` maps exact flags and species. No gameplay/default changes or merge to overhaul. Big Steve owns independently qualified integration and the visual-reaction checkpoint.

Use `qa/inspect.gd`, `qa/fit_boneframe.gd`, `qa/live_combat.gd`, `qa/fit_cleanup.gd`, `qa/continue.gd`, `qa/marker_search.gd` and `qa/asset_contracts.py` with `--batch=NN`, and separately the named flag from `batch_specs.json` to compare legacy/candidate. Use fresh external APPDATA and height-tile/test output paths, fixed 60Hz Godot 4.8 Forward+, with the established shared GPU lock. Actual movement controller, damage, timer and save authority remain live; controlled targets/segments in QA are not new AI behavior. `qa/marker_search.gd` is diagnostic only, evaluates candidate skin/first-volume selection at three actual poses. Keep fit decisions and failed checks visible in each batch review. Existing legacy reaction/attack fallback remains authoritative; do not use this as a substitute for Big Steve's later reaction work.

- [Batch 01: Irish elk, saiga, desert bighorn sheep and Harrington goat](b01/REVIEW.md)
- [Batch 02: broad-fronted moose, plains zebra, macrauchenia and roe deer](b02/REVIEW.md)
- [Batch 03: cave hyena, canyon jackal, bear-dog and cave lion](b03/REVIEW.md)
- [Batch 04: Homotherium, cougar, Eurasian lynx and Arctodus](b04/REVIEW.md)
- [Batch 05: Daeodon, forest brown bear, Bootherium and Titanohyrax](b05/REVIEW.md)
- [Batch 06: Toxodon, Sivatherium, Edmontosaurus and Ankylosaurus](b06/REVIEW.md)
- [Batch 07: Diplodocus, Iguanodon, Paraceratherium and Styracosaurus](b07/REVIEW.md)
- [Batch 08: Amargasaurus, Kentrosaurus, American mastodon and fernback Brachiosaurus](b08/REVIEW.md)
- [Batch 09: Chalicotherium (held), Gigantopithecus, mossplate Stegosaurus and giant pika](b09/REVIEW.md)
- [Batch 10: marmot, ground squirrel, Chuckwalla (held) and Leptictidium](b10/REVIEW.md)
- [Batch 11: Megalania, ringtail (held), rock hyrax and European badger](b11/REVIEW.md)
- [Batch 12: Mesopithecus (held), pine marten and red squirrel](b12/REVIEW.md)
- [Batch 13: Cryolophosaurus, Albertosaurus, Pachycephalosaurus and Acrocanthosaurus](b13/REVIEW.md)
- [Batch 14: Coelophysis (held), Dilophosaurus, Therizinosaurus and Forest Allosaurus](b14/REVIEW.md)
- [Batch 15: Heterodontosaurus and Sinosauropteryx (both held)](b15/REVIEW.md)
- [Batch 16: Alpine chough, golden eagle, kestrel, great bustard (flight asset-only, ground held)](b16/REVIEW.md)
- [Batch 17: bearded vulture, canyon wren, Microraptor, tawny owl (ground held, glide/flight asset-only)](b17/REVIEW.md)
- [Batch 18: wild turkey (diagnostic hold)](b18/REVIEW.md)
