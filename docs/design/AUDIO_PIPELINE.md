# Audio pipeline: music, ambience and effects (Job 38)

## Immediate movement mix review · 24 December

Address [walking and foliage repetition](DEMONIC_INFESTATION.md#before-owner-playtesting-resumes) before continuing the owner sessions. The [P1 comparison](../reviews/P1_MOVEMENT_AUDIO.md) covers the existing clips, foot contact, cadence, surface levels and cave echoes. Confirm first-person movement is unobtrusive and the far camera still conveys enough surface detail. Keep this correction separate from final Job 38 production.

## Wave 1 delivered · 23 December 2026

Minimal Wave 1 is on `overhaul` at `36f5fc8`. The [music manifest](../../assets/audio/music/music_tracks.json) selects OGG tracks for title, peaceful day, night, combat, boss and arena. [SoundManager](../../scripts/core/sound_manager.gd) owns Master, Music, SFX, Ambience and Weather buses. [Regional ambience](../../scripts/systems/regional_ambience.gd) and the [weather manifest](../../assets/audio/weather/weather.json) support the environmental mix. The [Linux audio run](../reviews/PERFORMANCE_SPIKES.md) passed 305 checks.

**Remaining Job 38 work.** Start with the shipped cue inventory and [owner listening notes](../PLAYTESTS.md#feedback). Check existing material before generating replacements. Review the listening page, physical impacts, shields, rock and wall strikes, grabs, kicks and falls. Resolve outstanding names and source records, check loops and transitions in game, then run audio and budget checks. Keep audio changes separately reviewable.

## Owner answers, 16 Dec

1. **Sources:** local tools that an agent can download and run on command. They must be free to use; the only cost is agent time.
2. **Timing:** plan now, make last. Wave 1 subsequently landed early. The remaining production pass stays last.
3. **Music style:** a blend that changes with region and activity: primal and percussive, cinematic tribal, or ambient and sparse. The mapping is [below](#music-direction).

## Historical inventory before Wave 1 · 16 December

| Area | Before Wave 1 | Weakness at the time |
|---|---|---|
| Music | 5 states in `SoundManager.MUSIC_TRACKS`: TITLE, PEACE_DAY, NIGHT, COMBAT, ARENA. 4 tracks in `assets/audio/music/` and the title track in `assets/ui/` | WAV (about 7 MB), against the OGG rule. One day track for all 8 regions. No boss, raid, festival or cave music |
| Region ambience | One bed per region in `RegionalAmbience.APPROVED`. Seasonal layers and a winter blizzard on top. Cave beds in `assets/audio/cave/` | The region beds are 8-second loops at 16 kHz, so they repeat audibly and sound dull. No day and night versions. No one-shot spot sounds such as a distant bird or a far-off howl |
| Effects | 27 groups in `assets/audio/sfx/variant_groups.json`: voices, footsteps, combat, building, UI | One `animal_roar` group serves all 160 species in `regional_wildlife_catalog.gd`, from harvest mice to apex predators. No calls for idle, alarm, hurt or death |
| Sources | Procedural synths in `tools/audio/`, plus 102 agent-made Round 1 takes (OpenCode, Muse Spark, MiniMax), some of them owner-approved | No record of prompts, seeds or licences. File names carry the agent's name |

## Tools

These tools are free and run locally. All licence notes come from the projects' own pages, read on 16 Dec 2026. Read each licence file again before the first use, and record it in the manifest.

| Job | Tool | Licence | Notes |
|---|---|---|---|
| Music | [ACE-Step 1.5](https://github.com/ACE-Step/ACE-Step-1.5) | MIT | Full instrumental tracks, with vocals optional. [acestep.cpp](https://github.com/ServeurpersoCom/acestep.cpp) runs it on the CPU or through Vulkan, which matters on this laptop |
| Effects, ambience, loops | [Stable Audio 3](https://stability.ai/news-updates/meet-stable-audio-3-the-model-family-built-for-artistic-experimentation-with-open-weight-models) Small, Small SFX and Medium (open weights) | Stability AI Community License: free for organisations under $1M a year in revenue, and Stability says you own the outputs | [Audio Studio MCP](https://github.com/kanaworksai-hue/audio-studio-mcp) (MIT) gives an agent these models as tools. On Windows it uses NVIDIA CUDA |
| Short effects on the CPU | [Stable Audio Open Small](https://stability.ai/news/stability-ai-and-arm-release-stable-audio-open-small-enabling-real-world-deployment-for-on-device-audio-control) (341M) | Check the weights' licence before use | Built for CPUs and phones: foley, drum loops, textures, up to about 11 seconds |
| Editing and mastering | ffmpeg, SoX, Python (`numpy`, `soundfile`, `pyloudnorm`) and the synths in `tools/audio/` | Free | Trimming, fades, layering, loop seams, loudness, OGG export |

**Excluded:** any model whose weights forbid commercial use, such as MusicGen's CC-BY-NC weights. Paid generator services are excluded too.

**Hardware (owner, 16 Dec): the owner's desktop.** Generation runs on the desktop: an RTX 3060 Ti Founders Edition with 8 GB, on Linux Mint.

- CUDA on Linux is these tools' best-supported setup. ACE-Step 1.5 reports needing under 4 GB of VRAM.
- Measure peak VRAM during the tool spike before selecting a model. If Medium doesn't fit, use Small and Small SFX.
- Use the Linux desktop for integration and rendered Linux QA. Keep Windows checks and comparison clips separate.

**Desktop setup.**

- Run a Claude Code session on the desktop, in its own audio work folder, for example `~/christ-fallow-audio`. That folder holds:
  - a copy of `tools/audio/` and the cue sheet;
  - the generator installs, in a Python virtual environment;
  - the raw takes.
- The desktop needs an NVIDIA driver with CUDA. The install steps go in that folder's README, so they can be repeated.
- Model weights download from Hugging Face. The owner approves each download, with its size, first.
- Keep raw takes outside the repo. Transfer reviewed OGGs, cue sheets, prompt packs and manifest entries for Windows checks.
- The listening pages are plain HTML files, so the owner can play them on either machine.

## Workflow, per cue

1. **Cue sheet.** One row per cue, in `tools/audio/cues.csv`. Each row records:
   - the id and kind (music, ambience bed, spot sound or effect);
   - where it plays and what triggers it;
   - its length, whether it loops, and how many variants it needs;
   - its style family and loudness target;
   - three to five reference words.

   The sheet starts from the inventory above and the species catalogue.
2. **Prompt pack.** Each cue's prompt is a shared style line for its family, plus the cue's own words. The prompts sit beside the cue sheet, so a cue can be generated again later.
3. **Generate.** Make 6 to 8 candidates per cue, recording the tool, model version, seed and prompt. Raw output stays in the desktop's audio work folder, never in `assets/`.
4. **Agent pre-screen.** Automatic checks drop broken takes:
   - clipping, silence, or a length outside the target;
   - DC offset;
   - a loop seam that clicks (compare the end against the start);
   - a far-off spectrum or loudness;
   - anything that sounds like speech, where speech is wrong.

   About 3 candidates per cue survive.
5. **Edit.** Trim the take and add fades. Layer where it helps: a generated animal call over a synthesised breath, or a recorded-sounding hit over a low thump. Crossfade loops, then apply EQ.
6. **Master.**
   - Loudness targets: music −18 LUFS integrated, ambience beds −24 LUFS, spot sounds and effects peak-normalised with a true peak ceiling of −1 dBTP.
   - Formats: 44.1 kHz; music and beds in stereo; 3D effects in mono.
   - Export: OGG Vorbis at quality 5 to 6.
7. **Listening page.** For each cue, the page plays the survivors and the current cue side by side. The owner marks each one keep, rework or replace. Nothing reaches `assets/` without that mark.
8. **Integrate.**
   - Use neutral names, for example `sfx_voice_grunt_a_01.ogg`, `amb_siltfen_marsh_day.ogg` or `mus_combat_01.ogg`.
   - Update `variant_groups.json`, `MUSIC_TRACKS` and `RegionalAmbience`.
   - Rename the kept agent-named takes in the same pass, and update `verify_audio_system.gd`, which checks some of them by name.
   - Record every file's tool, model, seed, prompt and licence in `assets/audio/AUDIO_MANIFEST.json`.
9. **In-game check.** Record clips of each area. The owner approves them, then the audio gates and the binary budget check run.

## Music direction

The owner wants the style to follow region and activity. This is a proposed mapping; the owner confirms it in Job 38's style test.

| When | Style | Proposed states |
|---|---|---|
| Exploring the wild regions, caves, the high peaks, the marsh | Ambient and sparse | One exploration bed per region family, plus cave |
| The settlement by day, the hearth at night, festivals, the arena | Primal and percussive: hand drums, bone flute, throat singing, chant | Settlement day, hearth night, festival, arena |
| Combat, raids, bosses (Bone-Tooth, the Hollow Jaw guardian), the title and conquest | Cinematic tribal: primal instruments under a fuller score | Combat, raid warning, boss, title, victory |

The proposed expansion would take Wave 1’s six states to about twelve. `SoundManager` already crossfades between states, so new states mostly need tracks and triggers.

## Ambience direction

- Each region gets a day bed and a night bed: 60 to 120 seconds, stereo, at 44.1 kHz, looping without a seam.
- Spot sounds play at random places and times over the beds, from the region's species and weather: birds, insects, distant calls, wind gusts, water. A short loop then stops sounding like a loop.
- The seasonal layers and the blizzard stay, remade at the same quality.

## Animal and tribal effects

- **Animals.** Group the 160 species by their base type and size, not one by one. Each group gets idle, alarm, attack, hurt and death calls, with 3 variants each. Apex animals and bosses get their own sets. The catalogue's `base_animal_type` and ecology tier are the starting groups.
- **Tribal voices.** Grunts, war cries, chants and the creator's voices A to C. AI voice output can sound wrong, so the owner may record some of these instead; the workflow takes recordings the same way.
- **K1 combat.** Weapon on body, shield, rock and wall at each strength band, plus grabs, kicks and falls.

## Proposed workflow for remaining Job 38 cues

1. **Tool spike, on the desktop.** Install the NVIDIA driver and CUDA if needed, then ACE-Step 1.5 and Stable Audio 3 (directly or through Audio Studio MCP). Time one music track, one ambience bed and three effects, and record the VRAM each one uses. The owner approves each download first.
2. **Style test.** Make two short samples of each music style for two regions, plus one ambience bed and one animal set. The owner picks the direction.
3. **Cue sheet and prompt packs**, for the whole game.
4. **Production**, in this order: music, region ambience, animals, tribal voices and combat, then UI and the rest. The owner reviews each batch on a listening page.
5. **Integration, renames, manifest, in-game clips and owner approval.**

## Budget

- At `487d5f5`, tracked `assets/audio/` occupies 32.16 MB including sidecars. The full asset tree is 146.02 MB. The following estimates are planning figures.
- About 12 music tracks of 2 to 3 minutes each, as OGG, come to roughly 30 to 40 MB.
- 16 region beds at 90 seconds come to about 15 MB.
- Effects stay small.
- The total must fit the `assets/` cap in AGENTS.md: 1024 MiB now, falling to 200 MB before the first V1 release. Measure the cap against the budget before Job 38 starts.

## Done when

- The owner approves the listening pages and the in-game clips.
- Every shipped file is in the manifest with its source and licence.
- Music and ambience are OGG, and no file names carry agent names.
- `verify_audio_system` and the other audio gates pass.
- The binary budget holds.
