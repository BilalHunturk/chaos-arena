# Combat Game Feel ("Juice") for Fast 2D Action / Platform Fighters: Best Practices and Concrete Values

Notes for the report writer. All frame counts assume 60 fps (1 frame = 16.7 ms) unless stated. Project baseline (from the brief, for comparison only): hitstop 0.05 s light (3 f) / 0.08 s heavy (~5 f); attack and jump input buffers 0.15 s (9 f); dash 0.4 s (24 f) with 0.15 s (9 f) i-frames, 1 charge, 2.5 s recharge; no coyote time, no sound, no hit-confirm cancels, no damage numbers, no camera punch/zoom, no kill slow-mo, no rumble, no squash-and-stretch. User does NOT want a dash-attack suggested.

Source-quality legend used below: **[primary]** = developer, game source code, or official patch notes; **[wiki]** = community frame-data wiki (generally reliable, datamined); **[secondary]** = press/aggregator; **[low]** = unattributed blog/guide, treat as unverified.

## Q1. What do developers of Smash, Hades, Dead Cells, Celeste, Hollow Knight, Rivals, etc. say about hitstop, screen shake, camera, hit flash and knockback scaling?

### Takeaway
Hitstop is universal but its length splits into two bands: roguelite/platformer games use very short freezes (Dead Cells: 1 frame + a short slowdown on crits; Celeste: 3 f on dash, 6 f on explosions), while platform fighters scale hitlag with damage and use much longer freezes (Smash Ultimate: about 6 f minimum, 15 f for a 15% hit, 30 f cap). Sakurai's refinements matter as much as length: both parties freeze equally, the victim vibrates with decaying amplitude, hurtboxes stay fixed, and multiplayer matches shorten hitlag and suppress slow-mo/zoom because the frozen pair is exposed to third parties.

### Cited Findings
**Masahiro Sakurai / Smash Bros. (hitstop design intent)**
- Sakurai defines hitstop as both parties momentarily freezing, "emphasizing the power of impact"; he calls it a crucial effect. [primary, translated column] — [Source Gaming translation of Sakurai's Famitsu column vol. 490](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/)
- Per that column: attacker and victim freeze for the exact same duration; stronger attacks get longer hitstop; damage is not the only factor, as each attack has its own modifier (Marth's sword tip gets more hitstop than the blade's edge); projectiles get comparatively less; electric attacks get an automatic increase; there is a hard cap (relevant for Hammer and Final Smashes). — [Source Gaming / Famitsu](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/)
- Sakurai deliberately *limits* hitstop in Smash because freezing both fighters gives a third player a chance to strike in free-for-alls. — [Source Gaming / Famitsu](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/)
- Vibration details: the victim vibrates to convey shock, and in Smash the attacker vibrates slightly too. Hurtboxes stay in place during the vibration so hits don't misfire. Grounded characters vibrate side to side, airborne ones up and down. Vibration strength adapts to camera distance and decays over the freeze. The attacker drifts at a barely perceptible speed during hitstop, and the victim switches to a painful hurt pose (4 frames from initial flinch to the hurt animation). — [Source Gaming / Famitsu](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/)
- Sakurai's 2022 YouTube channel ("Masahiro Sakurai on Creating Games") has a dedicated hitstop episode. It compares Ryu's Shoryuken with and without hitstop, the version with the pause feeling stronger. A follow-up video covers 8 hitstop refinements in Ultimate; press coverage cites shaking the hit character more, keeping the hitbox fixed, and reducing the shake gradually. [secondary; I could not retrieve the full list of 8] — [Kotaku](https://kotaku.com/super-smash-bros-masahiro-sakurai-game-design-youtube-1849457235); [GoNintendo](https://www.gonintendo.com/contents/13581-sakurai-s-latest-game-dev-video-features-8-hit-stop-techniques); [Nintendo Wire](https://nintendowire.com/news/2022/12/12/this-week-in-sakurai-12-5-12-11-fine-tuning-hit-stop-and-cheating-the-system/)

**Smash Bros. hitlag formulas (datamined)** [wiki]: [SmashWiki: Hitlag](https://ssbwiki.com/Hitlag)
- Melee: ⌊⌊⌊d/3 + 3⌋ × e⌋ × c⌋ frames. Brawl/Smash 4: ⌊⌊(d × 0.3846 + 5) × h × e⌋ × c⌋. Ultimate: ⌊⌊⌊(d × 0.65 + 6) × h × e × s⌋ × p⌋ × c⌋, where d = damage %, h = per-hitbox multiplier (default 1×), e = electric 1.5×, s = shield 0.67×, c = crouch-cancel 0.67×.
- Worked example, a 15% hit: Smash 64 10 f, Melee 8 f, Brawl/Smash 4 10 f, Ultimate 15 f. The Ultimate intercept means even a near-0% hit gets about 6 frames.
- Caps: Melee 20 f; Brawl onward 30 f (20 f for a crouch-cancelling victim).
- **Player-count multiplier (Ultimate):** p applies only when hitlag exceeds 10 f. It has no effect in 2-player matches, and its values for 3 to 8 players fall from 0.925 to 0.75. Developers shorten long freezes when more players are present.
- Only the object that dealt damage freezes; other things such as projectiles in flight keep moving. No knockback means no victim hitlag, and no damage means zero hitlag.
- Stated purposes: confirm a hit connected, emphasize strong attacks, and give the defender time to react (SDI, smash directional influence). Hitboxes stay active during hitlag.

**Rivals of Aether** [wiki/community + official API docs]
- Community glossary formula: hitpause = Base_Hitpause + (Hitpause_Scaling × Percent_After_Hit × 0.05) + Extra_Hitpause, with base, scaling and extra set per hitbox. Most hitboxes have no extra. — [Rivals Academy glossary](https://rivals-academy.pages.dev/library/glossary)
- The official workshop API exposes `get_hitstop_formula(damage, hitstop scale, extra hitpause)`. — [rivalsofaether.com: get_hitstop_formula](https://rivalsofaether.com/get_hitstop_formula/)
- A patch note changed hitpause from knockback-based to damage-based, which "generally decreases hitpause for most moves." [I could not confirm which Rivals title or patch.] — [SteamDB patch notes](https://steamdb.info/patchnotes/17410831)

**Dead Cells (Motion Twin)** [primary interview]
- Sébastien Bénard: feedback references are fighting games (Street Fighter IV, BlazBlue, Garou: Mark of the Wolves). **Critical hits freeze the game for 1 frame, followed by a slowdown of "a few tenths of a second"**, plus blood spray and a specific impact sound. "It's the sum of all these things that create that feeling of weight." — [Game Developer: Designing the 50 weapons of Dead Cells](https://www.gamedeveloper.com/design/designing-each-of-the-50-weapons-in-i-dead-cells-i-to-feel-distinctive)
- Producer Steve Filby: animation weight was tuned by adding "an extra frame or two so that it lasts 0.2 of a second longer." A fast pipeline (3D animation under pixel art) let tweaks reach the game in 30-60 min instead of 3-4 days of re-animation. — [Game Developer](https://www.gamedeveloper.com/design/designing-each-of-the-50-weapons-in-i-dead-cells-i-to-feel-distinctive)
- A third-party guide claims Dead Cells freezes 2-3 frames on every melee hit, longer on killing blows, and pauses about 0.5 s with a camera zoom on boss deaths. [low; it conflicts with Bénard's "1 frame on crits"] — [gamedo-live guide](https://gamedo-live.pages.dev/news/game-feel-juice-guide-indie-devs)

**Celeste (Maddy Thorson / Noel Berry), from the released Player.cs source** [primary code]: [NoelFB/Celeste Player.cs](https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs)
- `DashBegin`: `Celeste.Freeze(.05f)` (a **3-frame global freeze on every dash start**), only if `Engine.TimeRate > 0.25f`; `ExplodeLaunch`: `Celeste.Freeze(.1f)` (6 f); crystal-spinner hit: `Celeste.Freeze(0.01f)`.
- Screen shake is **directional and short**: `DirectionalShake(DashDir, .2f)` on every dash (0.2 s along the dash direction); `DirectionalShake(-UnitY, .1f)` on super-bounce; `DirectionalShake(UnitX*dir, .1f)` on side-bounce; plain `level.Shake()` on death.
- The dash also spawns `SlashFx.Burst` (a slash streak) and a screen-space displacement ripple: `Displacement.AddBurst(Center, .4f, 8, 64, .5f, …)`.

**Hollow Knight (Team Cherry)**
- I found no developer-sourced nail hitstop value. A low-quality guide says Hollow Knight's attack windup poses run 6-14 frames depending on weapon, and suggests 4-8 frames of hitstop for sword hits as a generic guideline, with over 20 frames feeling "like a bug." [low] — [freegamesprites game-feel guide](https://freegamesprites.com/es/news/game-feel-2d-combat-juice-tricks); [gamejuice: hit-stop frame trick](https://gamejuice.pages.dev/articles/hit-stop-frame-trick)
- A design commentary notes Hollow Knight freezes the game every time the player takes damage. [secondary, not opened] — [Jason de Heras thread (Threadreader)](https://threadreaderapp.com/thread/1385104062157254660)

**Screen shake technique**
- Squirrel Eiserloh, GDC 2016 "Math for Game Programmers: Juicing Your Cameras With Math" introduced the widely copied **trauma model**: gameplay adds trauma (0-1, clamped), trauma decays linearly, visible shake = trauma^exponent, and offsets come from Perlin noise rather than random values (smooth, and each axis uses a different noise seed). — [GDC Vault session](https://gdcvault.com/play/1023146/); [Godot camera system doc describing the model](https://www.strayspark.studio/docs/godot-camera-system/noise-and-shake)
- Concrete reference values from Bevy's official 2D screen-shake example, which follows Eiserloh's talk: `TRAUMA_EXPONENT = 2.0`, `TRAUMA_DECAY_PER_SECOND = 0.5` (full trauma gone in 2 s), `MAX_ANGLE = 10°` roll, `MAX_TRANSLATION = 20 px`, `NOISE_SPEED = 20`, `TRAUMA_PER_PRESS = 0.4`, with noise seeds offset 0/100/200 for rotation/x/y. — [Bevy example: 2D screen shake](https://bevy.org/examples/camera/2d-screen-shake/)
- Jan Willem Nijman (Vlambeer), "The Art of Screenshake": shake the screen *slightly in the opposite direction of the player's gunfire* (directional kick, not random). — [Game Developer](https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games)

### Inferences
- The project's 3 f / 5 f hitstop sits in the Dead Cells/Celeste band, not the platform-fighter band. For a knockback brawler, a Smash/Rivals-style formula (base + damage- or knockback-scaled term + per-move multiplier + cap) would let finishers read heavier, for example about 3-4 f for light hits, 6-10 f for finishers and kills, and a cap around 12 f. These are suggested values, not sourced ones.
- In 3v3 (6 players), Sakurai's third-party concern and Ultimate's p multiplier (0.75-0.925 for 3+ players) both argue against long freezes. Keeping heavy hitstop short (≤ ~8 f) and letting a dash break it (already done) is consistent with this.
- The cheapest high-value upgrade to the existing hitstop is Sakurai-style victim vibration during the freeze: horizontal if grounded, vertical if airborne, amplitude decaying to 0, sprite-only so the hurtbox stays fixed. A slight attacker vibration can be added on heavy hits.
- Shake should be directional and short (Celeste 0.1-0.2 s along the hit/dash vector; Nijman shakes opposite the shot) and trauma-based so that stacked hits don't explode. On a phone screen, 20 px and 10° roll (Bevy desktop defaults) are likely too strong; scale by viewport. In a deterministic sim, shake, flash and vibration must be cosmetic (client-side, outside the sim), whereas hitstop that freezes positions must be part of the sim.

### Gaps
- No primary-source hitstop numbers for Hades, Hollow Knight, Brawlhalla, Nidhogg or TowerFall were found.
- The full list of Sakurai's "8 hitstop techniques" video could not be retrieved (403 on the summary page); only partial press descriptions are available.
- No developer-sourced numbers were found for hit flash duration (white flash frames) or knockback-scaling formulas outside Smash.

## Q2. Typical values for input buffers, coyote time, jump buffering and cancel windows

### Takeaway
Celeste's source sets coyote time (JumpGraceTime) to 0.1 s (6 f), and Smash Ultimate's universal buffer is 9 frames (Brawl's was 10), so the project's 0.15 s (9 f) buffer matches Smash. Long buffers are criticized for unintended buffered actions. Supergiant's first Hades II patch explicitly made dashing out of attack recovery "more reliable," which shows that recovery-cancel-into-dash is a core affordance in Hades-like combat.

### Cited Findings
- **Celeste constants** [primary code]: `JumpGraceTime = 0.1f` (coyote time, 6 f); `VarJumpTime = 0.2f` (variable-height jump hold window); `CeilingVarJumpGrace = 0.05f`; `WallJumpForceTime = 0.16f`; `WallSpeedRetentionTime = 0.06f`; `BounceAutoJumpTime = 0.1f`; `DashCooldown = 0.2f`; `DashRefillCooldown = 0.1f`. A dash press is buffered (`Input.Dash.ConsumeBuffer()` in `StartDash`). — [NoelFB/Celeste Player.cs](https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs)
- The Celeste Wiki says coyote time is about 5 frames [wiki; conflicts slightly with the code's 0.1 s = 6 f]. A low-quality guide lists Celeste as "6-frame coyote, 6-frame buffer" (no code reference). — [Celeste Wiki](https://celestegame.fandom.com/wiki/File:Wave_hyper.gif); [freegamesprites](https://freegamesprites.com/ja/news/2d-platformer-jump-feels-floaty-fix)
- Maddy Thorson's "Celeste & Forgiveness" lists the hidden assists: coyote time, jump buffering ("you will jump on the exact frame that you land"), **half gravity at the jump apex**, jump corner correction, dash corner correction, semi-solid popping, lift-momentum storage "for a few frames," a wall jump allowed **2 px** from a wall (a quarter tile at 320×180), a super-wall-jump window of about 5 px, and a stamina refund grace window. Exact durations are not given there. [primary] — [Maddy Makes Games: Celeste & Forgiveness](https://maddymakesgames.com/articles/celeste_and_forgiveness/index.html)
- Dead Cells has a coyote-time equivalent ("just in time jump") plus climb assistance; Bénard says there are "about 30-40 such small techniques." [secondary, citing a GameSpot video with Bénard] — [80.lv](https://80.lv/articles/dead-cells-hidden-tricks-that-make-the-game-feel-fair)
- **Smash input buffer** [wiki]: Brawl buffers 10 frames at the end of most animations; Ultimate's buffer is "**9 frames, down from 10**". Ultimate also buffers *held* inputs (hold through the end of an animation). Smash 4 resolves simultaneous inputs by priority: special > shield > attack > jump > stick. Documented downsides: unintended buffered actions can be deadly (e.g., a jab near a ledge becoming a neutral aerial), and they are more common online due to frame delay. — [SmashWiki: Input buffering](https://www.ssbwiki.com/Input_buffering)
- **Hades II Early Access Patch 1 (May 2024), official notes:** "You now can Dash out of many attack recovery animations more reliably"; Sprint "innately faster and turning is more responsive." Press summary: "dash canceling attacks has been made easier." [primary patch notes via Shacknews] — [Shacknews: Hades 2 patch 1 notes](https://shacknews.com/article/139921/hades-2-early-access-patch-notes-1)

### Inferences
- Coyote time of 0.1 s (6 f) is a well-sourced default (Celeste code) and is currently missing in the project. Recommend 5-6 frames, plus half gravity near the apex if jumps feel floaty or hard to aim.
- The project's 9-frame attack buffer equals Smash Ultimate's. Given Ultimate's documented misfires, consider shortening the attack buffer somewhat (e.g., 6-8 f) while keeping jump and dash buffers at 9 f. Buffer only the last input, and use a priority order (e.g., dash > attack > jump) when several fall in the window. This is a suggestion; no source gives per-action ideal values.
- Hit-confirm and recovery cancels: the strongest sourced precedent for a Hades-like game is "dash out of attack recovery." With the project's 1 charge and 2.5 s recharge, dash-cancelling recovery is self-limiting and does not need further restriction. A jump-cancel of recovery on hit (not on whiff) would be a common fighting-game pattern, but I found no Hades/Dead Cells-specific source for it.

### Gaps
- No primary numbers were found for Hades' attack buffer, dash-cancel windows or hit-confirm cancel windows.
- Celeste's exact jump-buffer duration was not confirmed from source (Input.cs was not in the visible file); 0.08-0.1 s is a community figure only.
- No primary Brawlhalla, Nidhogg or TowerFall timing data was found.

## Q3. Telegraphing and readability (windup vs. reaction time, anticipation frames, cues)

### Takeaway
Lab visual simple reaction time is about 213-231 ms, and web/phone click tests median about 273 ms because they include device latency. Swink's "correction cycle" of about 240 ms is commonly cited. Attacks meant to be reacted to therefore need windups well above that, plus multimodal cues (pose, glow/flash, sound). Developer sources describe cues qualitatively; I found no published numeric standard.

### Cited Findings
- Woods et al. (2015) measured a mean visual simple RT of 231 ms, or 213 ms after correcting for hardware delay. Human Benchmark's web test reports a median of 273 ms and a mean of 284 ms, a figure that includes device and browser latency. [secondary summaries of the study and the site] — [Blur Busters: Human reflex & input lag](https://www.blurbusters.com/human-reflex-input-lag-and-the-limits-of-human-reaction-time/2/)
- Steve Swink's *Game Feel* frames responsiveness around the human perceive-decide-act "correction cycle," about 240 ms for an average person. Secondary summaries also cite about 100 ms as the threshold above which lag is noticed. [secondary; I could not verify the book text] — [PocketGamer.biz](https://www.pocketgamer.biz/best-of-british-stephen-morris-considers-the-split-second-timings-needed-for-intuitive-controls)
- Mike Stout (Game Developer, 2015) says a "small delay" before an attack tells the player what is coming, so a hit feels fair. His cue palette: windup animation; particles gathering then a **bright flash** before firing; a reverse "vacuum-cleaner" charge-up sound; voice lines; force feedback. In realistic settings a sound plus a cocking animation can suffice. He gives no numbers. — [Game Developer: Enemy Attacks and Telegraphing](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing)
- A Dark Souls 3 breakdown describes an attack as anticipation, then attack, then recovery, with the hitbox active only in the middle phase. — [Game Developer: Anatomy of an Enemy Attack in Dark Souls 3](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
- Dead Cells animators extended anticipation and weight by adding frames ("an extra frame or two so that it lasts 0.2 of a second longer") and proposed backswing pauses ("pause for a second, and then hit?"). — [Game Developer: Dead Cells weapons](https://www.gamedeveloper.com/design/designing-each-of-the-50-weapons-in-i-dead-cells-i-to-feel-distinctive)
- Bénard's fairness principle: punishing players for something they couldn't know about doesn't feel fair. [secondary] — [80.lv](https://80.lv/articles/dead-cells-hidden-tricks-that-make-the-game-feel-fair)

### Inferences
- For a phone-browser PvP game, total perceived latency (touch sampling, browser frame, render and network) sits on top of a ~215-275 ms human RT. Heavy or unblockable attacks that are meant to be reacted to (e.g., the project's heavy hits that interrupt windups) likely need roughly 350-500 ms windups with a glow/flash and a sound cue. Fast light pokes can stay under RT but should be low-reward. These are suggested ranges, not sourced ones.
- The project already has a windup glow. Adding an audio cue (currently no sound) and a 1-2 frame bright flash at the windup-to-active transition would follow Stout's palette directly.

### Gaps
- I found no developer-published numeric "minimum telegraph" standard (e.g., Supergiant or Team Cherry frame counts for enemy windups).
- Hades player-attack windup frame data was not found.

## Q4. Dash/dodge design: duration, i-frames, recharge, "dash should feel instant," and the Hades II dash criticism

### Takeaway
Celeste's dash lasts 0.15 s (9 f) with a 0.2 s cooldown and is wrapped in a 3-frame freeze, a directional shake, a slash streak, a ripple and strong rumble. It is short and heavily juiced. Hades II's dash drew criticism at launch for a perceptible input-to-motion delay and for not being immediately repeatable. Supergiant's response, a card that makes the dash "immediate," explicitly traded a slightly shorter invulnerability window for it, which shows the i-frames are tied to dash motion.

### Cited Findings
- **Celeste:** `DashTime = 0.15f`, `DashSpeed = 240` (px/s in a 320×180 game), `DashCooldown = 0.2f`, `DashRefillCooldown = 0.1f`. Dash start: `Celeste.Freeze(.05f)`, `Input.Rumble(RumbleStrength.Strong, RumbleLength.Medium)`, displacement burst. In the coroutine: one `yield return null` frame, then speed applied, `SlashFx.Burst`, `DirectionalShake(DashDir, .2f)`. [primary code] — [NoelFB/Celeste Player.cs](https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs)
- **Hades II Patch 1 (official):** The Swift Runner Arcana "now also makes your Dash immediate (note the faster speed means you are invulnerable for very slightly less time)." Other notes: "You now can Dash out of many attack recovery animations more reliably" and "It is easier to Dash across chasms in Oceanus." [primary via Shacknews] — [Shacknews](https://shacknews.com/article/139921/hades-2-early-access-patch-notes-1)
- Before the patch, Supergiant said it had plans to improve the responsiveness of Melinoë's Sprint and Dash while keeping her distinct from Zagreus (i.e., not reverting to Zagreus' dash). [secondary press] — [GamesRadar](https://www.gamesradar.com/games/hades/hades-2s-first-patch-is-in-the-works-supergiant-wants-to-improve-the-roguelikes-dash-sprint-and-resource-gathering-but-dont-expect-too-many-balance-changes); [Kotaku](https://kotaku.com/hades-2-first-patch-faster-sprint-dash-resources-1851482260); [VideoGamer](https://www.videogamer.com/?p=496641)
- **The criticism (players, unmeasured):** "a very clear delay" vs. an "imperceptible delay" in Hades 1; "Input lag is not a feature"; "Zagreus's dash feels instant"; "like a multiplayer game with 200+ ping." Players disagreed on whether the i-frames themselves are delayed ("The iFrames are instant") or only the movement, and some called the Arcana fix "a solution to a created problem" that costs a card slot. [player forum, anecdotal] — [Steam discussion](https://steamcommunity.com/app/1145350/discussions/0/5796774377120161553)
- Melinoë's dash leaves a trail she must recover before dashing again, whereas Zagreus could re-dash almost immediately. Holding the button turns into Sprint, so attempted double-dashes became sprints, which felt like something had "gone horribly wrong." Dash spam was "Zagreus' mid-battle identity." [secondary press/opinion] — [Aftermath](https://aftermath.site/supergiant-hades-2-dash-chronos-difficulty/)
- Swift Runner sprint bonus values conflict (Maxroll: 5/7/10%; Fextralife: +20%). — [Maxroll Arcana guide](https://maxroll.gg/hades-2/guides/hades-2-arcana-guide); [Fextralife](https://hades2.wiki.fextralife.com/The+Swift+Runner)
- **Hades 1 i-frames, conflicting sources:** a wiki page says Zagreus is immune to all damage while dashing; PC Gamer says you normally get "a few frames of invincibility in the middle of a dash," extended on both sides by Athena's boon. [wiki vs. secondary] — [Hades Wiki: Unblockable](https://hades.fandom.com/wiki/Unblockable); [PC Gamer](https://www.pcgamer.com/hades-guide-tips-and-tricks)

### Inferences
- The lesson from Hades II for "dash should feel instant" is that visible motion, i-frames and audio/visual feedback must all begin on the input frame (or the next sim tick). Any startup frames before displacement read as input lag even when the i-frames are instant. The project should verify that its 0.15 s i-frames start on tick 0 of the dash and that displacement also starts on tick 0.
- The project's dash is long (0.4 s = 24 f) relative to Celeste (0.15 s) and front-loads only 0.15 s of i-frames. That is defensible for a PvP game (punishable dash end), but juice can make it feel snappier without changing balance: a 1-3 f freeze or flash at dash start, a directional shake (~0.1-0.2 s), a streak/afterimage, an ease-out velocity curve (fast first frames), and a sound. This stays consistent with the memory note that the dash must stay fast.
- With 1 charge and a 2.5 s recharge, the project is closer to Hades II's "judicious" dash than to Hades 1's spam. The Hades II backlash suggests clearly communicating recharge state (a UI pip or sound on refill), so a failed dash press never feels like dropped input. Buffering a dash press made just before the recharge ends is another option.

### Gaps
- No primary numbers were found for Hades 1 or Hades II dash duration, i-frame frames or re-dash cooldown (the Hades Fandom wiki Dash page returned HTTP 402). A Google Doc lists "Dash Frames: 7" for Zagreus, but its origin and meaning are unclear. [unverified]
- No measured frame count exists for Hades II's original dash startup delay.

## Q5. Other juice elements (kill slow-mo, camera punch/zoom, particles, damage numbers, squash-and-stretch, sound, haptics): what matters most and what's overused

### Takeaway
Developers consistently pair the freeze with sound and particles: Dead Cells credits "the sum" of a freeze, a short slowdown, blood spray and a specific impact sound. Smash Ultimate's kill-moment "Special Zoom" (slowdown, zoom, blue flash) is nearly disabled in matches with more than two players, which is directly relevant to 3v3. Web haptics work on Android Chrome but not iOS Safari. The "Don't Juice It or Lose It" counter-talk warns that effects that ignore context hurt immersion.

### Cited Findings
- **Dead Cells:** critical hit = 1-frame freeze, then a slowdown of a few tenths of a second, blood spray and a specific impact sound. — [Game Developer](https://www.gamedeveloper.com/design/designing-each-of-the-50-weapons-in-i-dead-cells-i-to-feel-distinctive)
- **Smash Ultimate "Special Zoom"** (internal design-doc name "Decisive Impact"): on certain strong hits, the background flashes blue with sparks toward the impact, time slows substantially and the camera zooms. **In matches with more than two players the slowdown and zoom are "nearly non-existent."** It is also suppressed when the target is invincible, in the last 5 s of timed matches, and during Final Smashes. The slowdown factor and duration are undocumented. [wiki] — [SmashWiki: Special Zoom](https://www.ssbwiki.com/Special_Zoom)
- **Celeste rumble mapping** [primary code]: dash = Strong/Medium; throw = Strong/Short; super-bounce and side-bounce = Medium/Medium; red-dash wall hit = Medium/Short; landing, drop, bounce and climb-jump = Light/Short or Light/Medium; continuous Light/Short while tired. — [NoelFB/Celeste Player.cs](https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs)
- **Web haptics on phones:** Safari on iOS does not support `navigator.vibrate()` (caniuse, through 26.x), and the W3C implementation report says WebKit has never shipped it. Android Chrome supports it. A workaround library triggers iOS haptics by toggling a hidden `<input type="checkbox" switch>` (Safari 17.4+) and falls back to `navigator.vibrate()` on Android. — [caniuse: navigator.vibrate](https://caniuse.com/mdn-api_navigator_vibrate); [W3C Vibration implementation report](https://w3c.github.io/vibration/reports/implementation.html); [web-haptics browser support](https://www.mintlify.com/lochie/web-haptics/advanced/browser-support)
- **"Juice It or Lose It"** (Martin Jonasson & Petri Purho, 2012, block-breaker demo): juicy things "wobble, squirt, bounce around, and make little cute noises." Layers added live include particles, screenshake, sound, animation, ball trail and tweening. [GDC Vault listing + secondary summaries; the venue is reported inconsistently as GDC Europe 2012 / Nordic Game Indie Night] — [GDC Vault](https://gdcvault.com/play/1016487/Juice-It-or-Lose); [gamejuice summary](https://gamejuice.pages.dev/articles/juice-it-or-lose-it-lessons); [Bayreuth lecture PDF](https://medienwissenschaft.uni-bayreuth.de/wp-content/uploads/GxD-10-Game-Feel.pdf)
- **Counterpoint:** Folmer Kelly, "Don't Juice It or Lose It" (GDC Europe 2014): "through the idea that adding polish makes a game feel more alive, we're actually losing a level of immersion" when effects ignore the game's context. — [GDC Vault](https://gdcvault.com/play/1020861/Don-t-Juice-It-or)
- **Vlambeer, "The Art of Screenshake"** (Jan Willem Nijman, about 45 min, ~30 incremental tweaks to a dull shooter). Examples: directional screenshake opposite the gunfire, and a 33% chance that enemies explode harmlessly on death. — [Game Developer](https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games). Community recreations list this order: animation, lower enemy HP, rate of fire, bigger bullets, muzzle flash, bullet speed, inaccuracy, impact effects and hit reactions, enemy knockback, **permanence** (corpses, shells, smoke stay), camera lerp, screenshake, **player knockback/recoil**, **hit pause**, random explosions, slow motion, sound. [secondary/community] — [DK Liao recreation devlog](https://dkliao.itch.io/the-art-of-screenshake-recreation/devlog/451576/quick-breakdown-of-all-the-effects); [Bayreuth lecture PDF](https://medienwissenschaft.uni-bayreuth.de/wp-content/uploads/GxD-10-Game-Feel.pdf)

### Inferences
- **Sound is the biggest gap.** Every primary source above (Dead Cells, Stout, Jonasson/Purho, Nijman) treats sound as a core impact layer, and the project has none. Impact SFX synced to the hitstop start frame, with variants by weight (light/heavy/finisher) and slight random pitch, is likely the highest-return addition.
- **Kill slow-mo in 3v3:** following Smash's choice to suppress Special Zoom with more than two players, a global time-slow is a poor fit for a 6-player deterministic sim, since it would slow everyone and must stay in lockstep. Prefer cosmetic, per-client effects outside the sim: a short camera punch/zoom toward the kill on the killer's and victim's own screens, a flash, a longer hit SFX tail, and maybe a 1-frame extra freeze inside the sim for the involved pair only.
- **Haptics:** feasible on Android via `navigator.vibrate` (short pulses mapped like Celeste's Light/Medium/Strong). iOS needs the switch-checkbox workaround (likely only within user-gesture handlers) or should be skipped. Haptics should be optional and off by default if battery or annoyance is a concern.
- **Damage numbers** are not part of the cited developer canon for this genre (Smash shows % on the HUD, not floating numbers). In a cluttered 6-player phone screen they risk the "context-free juice" problem Kelly warns about. Consider them optional or only for crits/finishers.
- **Squash-and-stretch** is part of the Jonasson/Purho "wobble/bounce" vocabulary. Cheap uses include a jump takeoff stretch, a landing squash, and a hit-reaction squash on the victim during hitstop.

### Gaps
- No primary source gives numbers for camera punch/zoom magnitude, kill slow-mo factor/duration (Special Zoom's factor is undocumented even on SmashWiki), or damage-number design in action games.
- I could not confirm whether Hades uses an end-of-encounter slow-mo, or find its parameters.
- No primary data was found on which juice elements players value most (no player studies located in this pass).

## Q6. Well-known talks and articles (reference list for the report)

### Takeaway
The core canon is Jonasson & Purho "Juice It or Lose It" (2012), Nijman "The Art of Screenshake" (2013), Eiserloh "Juicing Your Cameras With Math" (GDC 2016, trauma shake), Sakurai's Famitsu column and his 2022 YouTube hitstop videos, Swink's *Game Feel* (2008), Maddy Thorson's "Celeste & Forgiveness," and the released Celeste Player.cs as a concrete numeric reference. Kelly's "Don't Juice It or Lose It" (2014) is the main counterpoint.

### Cited Findings
- Jonasson & Purho, "Juice It or Lose It." — [GDC Vault](https://gdcvault.com/play/1016487/Juice-It-or-Lose)
- Folmer Kelly, "Don't Juice It or Lose It" (GDC Europe 2014). — [GDC Vault](https://gdcvault.com/play/1020861/Don-t-Juice-It-or)
- Jan Willem Nijman, "The Art of Screenshake." — [Game Developer](https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games)
- Squirrel Eiserloh, "Math for Game Programmers: Juicing Your Cameras With Math" (GDC 2016). — [GDC Vault](https://gdcvault.com/play/1023146/); worked implementation: [Bevy 2D screen shake](https://bevy.org/examples/camera/2d-screen-shake/)
- Sakurai, hitstop column and videos. — [Source Gaming translation](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/); [Kotaku on the YouTube channel](https://kotaku.com/super-smash-bros-masahiro-sakurai-game-design-youtube-1849457235)
- Maddy Thorson, "Celeste & Forgiveness." — [maddymakesgames.com](https://maddymakesgames.com/articles/celeste_and_forgiveness/index.html); Celeste source: [NoelFB/Celeste Player.cs](https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs)
- Dead Cells feel/weapon design interview (Bénard, Filby). — [Game Developer](https://www.gamedeveloper.com/design/designing-each-of-the-50-weapons-in-i-dead-cells-i-to-feel-distinctive)
- Mike Stout, "Enemy Attacks and Telegraphing." — [Game Developer](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing)
- Frame-data references: [SmashWiki Hitlag](https://ssbwiki.com/Hitlag), [SmashWiki Input buffering](https://www.ssbwiki.com/Input_buffering), [SmashWiki Special Zoom](https://www.ssbwiki.com/Special_Zoom), [Rivals Academy glossary](https://rivals-academy.pages.dev/library/glossary)

### Inferences
- For implementation, the Celeste Player.cs constants and the Smash Ultimate hitlag formula are the two most concrete, copyable numeric references; the rest of the canon is qualitative.

### Gaps
- No GDC talk specifically on Hades combat feel (dash, hitstop) was found in this pass. Supergiant's public statements on Hades II's dash come via patch notes and press, not a talk.
- Steve Swink's book numbers (100 ms / 240 ms) were verified only via secondary sources.
