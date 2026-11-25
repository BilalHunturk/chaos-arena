# Combat Audio, Visual Readability in Chaos, and Friends-Only Onboarding/Retention (for a 2D mobile-browser 3v3 CTF brawler)

Notes compiled 2026-11-21. Scope: practical, cheap-to-implement best practices. Project context (from assignment, not researched): Kaos Arena has no sound at all, blue/red scarves + foot rings, red blood particles, warm sandstone background, 6 players on a phone screen, browser-based, Turkish UI, no tutorial/lobby yet.

Source-quality legend used below: [primary] = developer/official/standards body; [secondary] = journalist/analyst write-up; [community] = fan wiki/forum/blog. Some sources were seen only via search-result summaries (page not opened) and are flagged "(summary only)".

---

## 1. Combat audio: what to add first, how to layer/mix it, how big games use audio for readability, free legal SFX sources, and mobile-browser audio constraints

### Takeaway
Audio in competitive team games is designed first as *information* (who is threatening me, did my hit land, did an objective change hands) and only second as spectacle: Overwatch's whole audio direction was "Play by Sound," built around a threat-based mix rather than "loudest wins." For a small team, the high-value set is: hit-confirm/impact synced to the hitstop frame, attack whoosh, dash, kill/KO, and objective (flag) callouts with ducking, using 3–5 variants plus small random pitch; source from CC0 packs (Kenney, ChipTone) and unlock Web Audio inside the first tap (on iOS, touchend/click, not touchstart).

### Cited Findings

**Audio as gameplay information (Overwatch, Riot)**
- Overwatch's GDC 2016 talk "Overwatch – The Elusive Goal: Play by Sound" (Scott Lawlor, Tomas Neumann) [primary]: early in production the game director set "Play by Sound" as a goal. — [GDC Vault](https://gdcvault.com/play/1023010/Overwatch-The-Elusive-Goal-Play); [Game Developer](https://gamedeveloper.com/audio/video-how-i-overwatch-i-was-designed-so-people-could-play-by-sound-)
- Lawlor said standard HDR mixing ("the loudest sound wins") wouldn't work, so they built a system that changes the mix based on which enemies pose the greatest threat; he called it "maybe the most important feature we added to the game when it comes to playing by sound." Each other player got an "importance" value in the mix. — [PC Gamer](https://www.pcgamer.com/how-overwatch-uses-sound-to-pinpoint-threats-you-cant-see/) (summary only; page fetch truncated); [PCGamesN](https://pcgamesn.com/overwatch/overwatch-devs-on-creating-a-game-you-can-play-by-sound-and-announcing-dolby-atmos-support)
- Overwatch split the audio goal into five pillars: Hero VO, a clear mix, pinpoint accuracy, gameplay information, and "Pavlovian response" (sounds the player learns to react to reflexively). — [Audiokinetic blog, Overwatch Game Audio Using Wwise pt.1](https://blog.audiokinetic.com/overwatch-game-audio-using-wwise-1/) (summary only; direct fetch returned 403)
- Every Overwatch character has a unique footstep sound, treated as an important cue; voice-over is narrowed to the most informative clips rather than playing every grunt/taunt. — [PC Gamer](https://www.pcgamer.com/how-overwatch-uses-sound-to-pinpoint-threats-you-cant-see/) (summary only)
- Overwatch ultimates have different voice lines for enemy vs friendly casts (fan rule of thumb: English = friendly, hero's native language = enemy, e.g., Mercy's German enemy line); some heroes break the rule. — [Blizzard forums](https://us.forums.blizzard.com/en/overwatch/t/anyone-else-get-confused-by-enemyally-ult-voicelines/748655) [community]; [GameSkinny](https://www.gameskinny.com/opinion/audiosyncrasy-analyzing-the-sounds-of-overwatch/) [community]
- Claim that Overwatch mixes enemy sounds louder than allied sounds — [GameSkinny](https://www.gameskinny.com/opinion/audiosyncrasy-analyzing-the-sounds-of-overwatch/); [Mein-MMO](https://mein-mmo.de/en/overwatch-ultimates-erkennen-ueberleben,81232) [community]; contradicted by forum players who say enemy/ally lines are now "too similar in volume" — [Blizzard forums](https://us.forums.blizzard.com/en/overwatch/t/anyone-else-get-confused-by-enemyally-ult-voicelines/748655). No official Blizzard statement found.
- Riot (League of Legends) "Clarity in League" [primary]: clarity = "the ability to understand what's happening in League and respond to it"; goals are clear gameplay, preserved hierarchy (most important thing draws most attention), and minimal visual *and audio* noise. High-damage/CC abilities get an **audio wind-up** as a telegraph (Zoe's Q is "bright, saturated, and has an audio cue ahead of time"; Taric's stun uses brightness + audio wind-up + a well-defined hitbox). — [Riot: Clarity in League](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/)

**Hitstop/hitlag and impact sync (Smash, Sakurai)**
- Sakurai (Famitsu column): attacker and target freeze for exactly the same time; stronger attacks get longer hitstop; per-attack modifiers (Marth sword tip extra, electric extra, projectiles less); hitstop has a hard cap; he keeps it shorter than he'd like because a frozen pair gives a third player a free hit in free-for-alls. Hit characters vibrate during hitstop (grounded: side-to-side; aerial: up-down), attacker vibrates slightly too, amplitude starts large and decays, and vibration scales with camera distance so it stays visible when zoomed out. Hurtboxes stay static during the shake. — [Source Gaming translation of Sakurai's Famitsu column vol. 490](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/)
- Smash gives higher hitlag to higher-damage attacks; example: a 15% move ≈ 10 frames of hitlag in Smash 64 and ≈ 15 in Ultimate. In Brawl a special sound effect plays during hitlag. — [SmashWiki: Hitlag](https://www.ssbwiki.com/Hitlag) [community]
- Sakurai wanted hits to look "exaggerated" with separate hurt animations for small, medium and large damage. — [Gameranx](https://gameranx.com/updates/id/474375/article/masahiro-sakurai-reveals-insane-details-put-into-hit-animations-for-smash-bros/) [secondary]
- Hades: Darren Korb (audio director/composer) and Greg Kasavin share sound design/implementation/VO direction duties at Supergiant. — [Inven Global](https://invenglobal.com/articles/14783/supergiant-games-how-indie-developers-made-goty-hades) (summary only). A UX analysis argues "every hit gives distinct feedback" in Hades and cites the Well of Charon as a tight sound/visual blend. — [Medium UX analysis](https://medium.com/@Nat.Rowley/how-hades-creates-a-responsive-underworld-915715a7c2a) [secondary, not a developer source]

**Layering, variation, pitch**
- Pitch shift a frequently repeated sound (footsteps, gunshots) "up or down by a small amount" on each play to reduce repetition; for combos, "successively increase the pitch" by one semitone per step (multiplier 2^(1/12) ≈ 1.06 per step); tie pitch to intensity (harder hit → higher pitch). The article gives no specific random range. — [Game Developer: The Power of Pitch Shifting](https://www.gamedeveloper.com/audio/the-power-of-pitch-shifting)
- A pool of distinct samples gives more variety than pitch shifting alone; intensity can be expressed by changing layer levels (e.g., a lighter hit with less sub-bass); silence/quiet moments make the next impact feel stronger. — [GameJuice: audio variation sound pool](https://gamejuice.pages.dev/articles/audio-variation-sound-pool) [community]
- Suggested hit layering: swing + impact + enemy reaction + damage confirmation; 3–5 variations per common action; volume variation about ±2–5 dB; randomized timing/filtering per layer. — [CreatorSoundsPro: Game Juice](https://creatorsoundspro.com/creating-game-juice-using-sound-effects-to-improve-player-feedback) [community/commercial blog]

**Mixing: ducking, priority, voice limiting**
- Ducking = lowering one signal when another is present (classic radio DJ example). — [Wikipedia: Ducking](https://Www.Wikipedia.org/wiki/Ducking)
- Valve's Source engine uses a priority system where higher-priority sounds can be flagged to duck lower-priority (flagged-as-duckable) ones. — [Valve Developer Wiki: Soundmixers.txt](https://developer.valvesoftware.com/wiki/Soundmixers.txt) [primary]
- Voice limiting/prioritization controls how many simultaneous instances of a sound play; profile to find mix groups with too many instances. — [Splice: How to design a dynamic game audio mix](https://splice.com/blog/?p=14733) (summary only)
- Wwise HDR ducks other sounds relative to the loudest active sound (the approach Overwatch said was insufficient on its own). — [Audiokinetic: Wwise HDR best practices](https://www.audiokinetic.com/en/blog/wwise-hdr-overview-and-best-practices-for-game-mixing)

**Accessibility: audio must not be the only channel**
- Xbox Accessibility Guideline 103: express key cues through multiple senses; visual-critical content should also be represented by at least one other sense (spatial audio or haptic); distinct pings/bells for new objectives or contact; damage halos and directional indicators can supplement audio. — [XAG 103](https://learn.microsoft.com/en-gb/gaming/accessibility/xbox-accessibility-guidelines/103) [primary]

**Free/legal SFX sources**
- Kenney audio packs list CC0 on their own pages: [UI Audio](https://kenney.nl/assets/ui-audio), [RPG Audio](https://kenney.nl/assets/rpg-audio), [Digital Audio](https://kenney.nl/assets/digital-audio), [Sci-fi Sounds](https://kenney.nl/assets/sci-fi-sounds), [Music Jingles](https://kenney.nl/assets/music-jingles). Kenney "Impact Sounds" is listed CC0 via a Godot Asset Library port — [Godot Asset Library](https://www.godotengine.org/asset-library/asset/edit/7694) (Kenney's own Impact Sounds page not verified). Claim that all Kenney audio is CC0 and commercial-use-OK comes from a secondary blog — [gtstu.com](https://gtstu.com/?p=5011).
- ChipTone (SFB Games): "All sounds created using ChipTone are FREE to use for any purpose, commercial or otherwise, under the CC0 licence." — [ChipTone on itch.io](https://sfbgames.itch.io/chiptone) [primary]
- jfxr: "Any sound you create with jfxr is entirely yours… including commercial projects." — [jfxr GitHub](https://github.com/ttencate/jfxr) [primary]
- jsfxr (sfxr port, also usable as a runtime JS library to synthesize sounds in-browser): npm listing shows no license for the package; no explicit statement found on generated-sound ownership. — [jsfxr GitHub](https://github.com/chr15m/jsfxr); [sfxr.me](https://sfxr.me)

**Mobile browser audio constraints (iOS Safari etc.)**
- MDN: starting Web Audio playback (`start()` on a source) outside a user-input handler is subject to autoplay rules; media with audio is generally blocked in a tab with no user interaction; allowed once the user has interacted (click, tap, key press). `navigator.getAutoplayPolicy("audiocontext")` can be checked at load to decide whether to show a "tap to start audio" prompt. — [MDN: Autoplay guide](https://developer.mozilla.org/en-US/docs/Web/Media/Guides/Autoplay) [primary]
- iOS has long required a user gesture to start an AudioContext or media element; developers report `touchstart` doesn't reliably unlock on some iOS versions, `touchend` does (touchstart may begin a scroll). — [WebKit Bugzilla 149367](https://bugs.webkit.org/show_bug.cgi?id=149367) (summary only); [community unlock gist](https://gist.github.com/kus/3f01d60569eeadefe3a1)
- howler.js: defaults to Web Audio and falls back to HTML5 Audio; HTML5 Audio is fine for music but poor for "low-latency, precision playback" (i.e., SFX). Howler auto-unlocks by playing an empty buffer on first touch (`Howler.autoUnlock`, can be disabled); a changelog entry records switching from touchstart to touchend to fix unlock on iOS 9. Audio sprites work with both backends. — [Mozilla Hacks: Simplifying audio in the browser](https://hacks.mozilla.org/2013/02/simplifying-audio-in-the-browser/); [howler.js changelog (mirror)](https://www.github.com/RDiaconeasa/howler.js/blob/master/CHANGELOG.md); [howler.js README (mirror)](https://github.com/hectorbastida/howler.js)
- A commercial SDK's audio manager notes the AudioContext must be created during a user gesture and `resume()` called during a user gesture "even if the state already reads 'running'." — [Scandit WebAudioContextManager.d.ts](https://cdn.jsdelivr.net/npm/@scandit/web-datacapture-core@8.3.1/build/js/private/customHowler/WebAudioContextManager.d.ts) [secondary, code comment]
- Known WebKit issues: AudioContext defaulting to "interrupted" where `.resume()` doesn't work; Web Audio stopping after Safari loses focus (reported regression in iOS 17.5.1); AudioContext failing to resume in WKWebView. — [WebKit Bugzilla 240646 (WKWebView)](https://bugs.webkit.org/show_bug.cgi?id=240646); [WebKit Bugzilla 273511](https://bugs.webkit.org/show_bug.cgi?id=273511) / [276016](https://auto-bugs.webkit.org/show_bug.cgi?id=276016) (summary only; exact mapping of these two bug numbers to the "interrupted" vs focus-loss reports not verified)

### Inferences
- **Priority order for a game with zero audio (cheapest → biggest perceived gain):** (1) hit-confirm/impact, 3 tiers (light/combo finisher/special) matched to hitstop length, fired on the *same frame* hitstop starts; (2) attack whoosh per character (Blade/Chain/Earth) so attacks are identifiable by ear — Riot's "audio wind-up as telegraph" maps directly to a short pre-attack cue on specials; (3) dash whoosh (memory note says dash must stay fast; short, bright, ≤150 ms); (4) KO/kill sting distinct from regular hits; (5) flag events: picked up / dropped / returned / captured, with *different* sounds for "our team" vs "enemy team" (Overwatch enemy/friendly ult-line principle) plus short Turkish announcer lines or a text banner (e.g., "Bayrağımız alındı!" / "Düşman bayrağı bizde!" / "Sayı!"); (6) UI taps/countdown (Kenney UI Audio); (7) low-volume music loop last.
- Use Smash's rule: hitstop (and therefore the impact sound's weight) scales with damage, capped. Because Kaos Arena is 3v3 (third parties can punish frozen players), keep hitstop short, as Sakurai does for free-for-alls.
- Mix rules for 6 players on phone speakers: cap simultaneous instances per sound (e.g., 2–3 hits at once), duck combat SFX ~6–10 dB under flag/announcer callouts, and favor own-player and "attacks hitting me" sounds over distant ally sounds (a cheap version of Overwatch's importance system: volume by relevance to the local player, not by loudness). Specific dB values are practitioner convention, not sourced.
- Unlock audio on the tap of the existing "join room"/name-entry button (a natural user gesture), using `touchend`/`click`, and re-check `ctx.state` on `visibilitychange` to recover from iOS focus-loss suspension.
- Because phone players often play muted, every audio cue must also have a visual counterpart (XAG 103) — flag events need on-screen banners/icons regardless.
- jsfxr can generate placeholder SFX at runtime with zero asset weight, useful before sourcing better samples; for shipped sounds prefer Kenney/ChipTone (explicit CC0).

### Gaps
- No primary Supergiant source found on how Hades' hit sounds are built or synced (Gameplay.co "Sound of Hades" episode and the Noclip documentary are likely sources but were not accessed).
- No primary Smash/Brawl Stars source on hit sound design scaling with damage, or on Brawl Stars audio design for enemy cues.
- Freesound CC0 licensing was not researched in detail (Freesound hosts mixed licenses; filter by CC0 — unverified here).
- No sourced numeric guidance on random pitch range (commonly quoted ±1–2 semitones is practitioner lore, not verified) or ducking dB.
- `navigator.getAutoplayPolicy` browser support (Safari/Chrome) not verified; MDN page shows it, but it may be Firefox-only.
- Current (2026) iOS Safari Web Audio latency/behavior not benchmarked in sources found.

---

## 2. Visual readability in chaotic team fights on a small phone screen

### Takeaway
The industry rules converge: preserve a hierarchy (important = brightest/most saturated/most opaque; environment muted, UI controlled, VFX highest), never let color be the only team signal, and use the colorblind-safe pair orange vs blue (light blue vs dark orange) rather than red vs blue/green. Brawl Stars' mobile solution — a colored ring at each character's feet, with a distinct color for "me" (green) vs allies (blue) vs enemies (red) — is the closest proven template to Kaos Arena's current foot rings.

### Cited Findings

**Hierarchy, value/saturation, noise (Riot)**
- Riot's clarity goals: clear gameplay, preserved hierarchy (attention should match importance: damage, CC, dodgeability, impact on play), minimal noise; spells with big gameplay effects are the exception allowed to be loud. Hitboxes must match VFX ("mismatches are a major source of frustration"); projectiles should show travel direction even when still (often a blurred tail). — [Riot: Clarity in League](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/) [primary]
- Silhouette: each champion needs a "defining primary characteristic that's unique to that champion"; silhouettes hint at source of power; facing direction must read at a glance; animation is a bonus differentiator, not the main one. — [Riot: Clarity in League](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/)
- Riot's VFX update goals are ranked so "gameplay readability will always prevail over thematic resonance"; a Garen auto-attack VFX was toned down for being too bright/opaque for the hierarchy guidelines. — [Riot: Behind the scenes of VFX updates](https://www.leagueoflegends.com/en-us/news/dev/dev-behind-the-scenes-of-vfx-updates/) (summary only); [Riot VFX Style Guide 2017](https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/) [primary] — style guide's first goal is visual clarity for gameplay; higher value range and higher saturation range draw more focus.
- Summary of Riot's VFX style guide [secondary]: primary elements get "high color values, clear silhouettes, high opacity, and a sharp focal point," secondary elements lower value/opacity and blurred shapes; avoid pure 0% black / 100% white except an "instantaneous primary flash"; saturation hierarchy: environment muted < UI controlled < VFX highest; limit alpha layering because "over-layering creates messy, illegible shapes"; three-stage timing (anticipation → impact peaking "within the first quarter of the effect's lifespan" → dissipation); keep effects short because lingering particles cause overdraw, hide silhouettes and drop frame rate on weak hardware. — [VFX Apprentice: 10 tips from the LoL VFX Style Guide](https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips)

**Team color and own-character marking**
- Overwatch: readability "formed the bedrock" of hero design; the team asked whether abilities/effects add too much visual complexity. — [Cook and Becker: Designing Overwatch (quoting The Art of Overwatch 2)](https://cookandbecker.com/en/article/378/designing-overwatch.html) [secondary quoting primary book]
- Overwatch kept fixed red (enemy)/blue (ally) effect colors so players aren't confused about which effects hurt them (forum reply, author not confirmed as developer). — [Blizzard forums: Team Effect Colors](https://us.forums.blizzard.com/en/overwatch/t/team-effect-colors/206097) [community]
- Brawl Stars color code: your own character is green, allies and their attacks are blue, enemies and their attacks are red. — [TV Tropes: Brawl Stars](https://tvtropes.org/pmwiki/pmwiki.php/VideoGame/BrawlStars) [community]
- Brawl Stars: every character has a circle at its feet — blue = friendly, red = hostile; a second same-color ring indicates a charged special. — [Red Bull: Brawl Stars iOS tips](https://www.redbull.com/int-en/brawl-stars-ios-ipad-iphone-tips) [secondary]
- Brawl Stars brawler design must convey role, silhouette and function almost at once ("lives or dies on fast readability"). — [GameDev.net: Making of a Brawler](https://gamedev.net/news/4113-making-of-a-brawler-character-creation-for-brawl-stars-clip-3/) (summary only; talk summary, not a Supercell statement)

**Colorblind-safe colors / not relying on color**
- Game Accessibility Guidelines: "use colour as a back-up for another means of communicating the information"; red most commonly appears darker to colourblind players; if you only need to distinguish two teams, **orange vs blue works for the three most common types**, and adding a contrast difference (**light blue vs dark orange**) covers some edge cases; examples include For Honor (always orange/blue) and Splatoon (color lock). Free choice of team colours is what colourblind players most often request; full-screen filters are a blunt last resort. — [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/ensure-no-essential-information-is-conveyed-by-a-fixed-colour-alone/) [primary]
- Creative Assembly: for team games, let the player set colours for "my team" and "opposing team." — [Creative Assembly: Designing for Colour-Blindness](https://creative-assembly.com/node/8005)
- Xbox guidance: aim to have no cue depend on color alone; let players pick colors when reliance is unavoidable; Microsoft's inclusive-design example of the problem is team jerseys distinguished only by color with no logo/symbol. — [XAG 103](https://learn.microsoft.com/en-gb/gaming/accessibility/xbox-accessibility-guidelines/103); [XAG 102: Contrast](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102); [Microsoft Inclusive Tech Lab: color blindness](https://learn.microsoft.com/en-us/surface/inclusive-tech-lab/vision-color-blindness) [primary]
- A VFX artist notes many games now let players customize VFX colors for color-blindness and prefers not to rely on color alone. — [RealtimeVFX: Diving into color](https://realtimevfx.com/t/diving-into-color-tips-tricks-i-use-for-using-color/16220) [community]
- Fixed red/blue also confuses spectators when teams swap sides between games; Overwatch considered custom outline colors. — [Dot Esports via search](https://dotesports.com/?p=12091) (summary only)

**Damage feedback**
- Smash: exaggerated hurt reactions in small/medium/large tiers; hit shake scales with camera distance so it reads when zoomed out. — [Gameranx](https://gameranx.com/updates/id/474375/article/masahiro-sakurai-reveals-insane-details-put-into-hit-animations-for-smash-bros/); [Source Gaming / Sakurai](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/)
- XAG 103 lists damage halos and directional indicators as supplements to audio. — [XAG 103](https://learn.microsoft.com/en-gb/gaming/accessibility/xbox-accessibility-guidelines/103)

### Inferences
- **Red team vs red blood vs warm sandstone:** Kaos Arena's red team color competes with red blood particles and sits on a warm background; GAG says red reads darker for colorblind players. Switching the "red" team to a dark orange is the guideline-backed pair (light blue vs dark orange), *or* keep team identity on shape/marker channels too (ring style, scarf + small team icon/banner). Also consider making blood less saturated or team-neutral so it doesn't read as "enemy team VFX."
- **Own-character highlight:** copy Brawl Stars' three-way code: local player gets a unique ring color/shape (e.g., green or white with a small arrow/name tag), allies blue, enemies orange/red. With 6 near-identical-scale sprites on a phone, "where am I?" is the first readability failure.
- **Relative (viewer-based) coloring** (my team always blue, enemy always orange/red on *my* screen, as Overwatch/Brawl Stars do) removes the "which team am I?" question; for a friends game, absolute team colors on scarves may still matter socially ("Kırmızı takım"), so the cheap compromise is relative colors for rings/VFX/UI and absolute colors only in lobby/score.
- Apply Riot's hierarchy to existing effects: slash VFX for *enemy hits on me* and specials = brightest; ally slashes lower opacity; screen shake reserved for hits involving the local player (shaking all 6 players' hits makes the screen unreadable). Keep particles short-lived (overdraw also matters on low-end phones).
- Flag carrier should be the single most salient object besides "me" (outline/glow + an edge-of-screen arrow when off-screen), since CTF readability hinges on "where is the flag."
- HUD minimalism: XAG/Riot logic suggests own HP/dash/special stay attached to the player (near the foot ring) where the eye already is, with the top bar showing only score + timer + flag status.

### Gaps
- No primary Supercell source on Brawl Stars readability/team-color rules (only fan wiki and Red Bull guide).
- No primary Blizzard source on Overwatch's enemy-red outline/ally-blue design rationale or its colorblind modes.
- No published guideline found on ally-vs-enemy VFX opacity ratios specifically (Riot's public clarity post doesn't cover it).
- No research found on minimum readable sprite/HUD sizes for phone-browser brawlers.

---

## 3. Onboarding a friends-only party brawler: quick join, learning by playing, first match, character select

### Takeaway
The proven pattern for browser/phone party games is "no install, no account": a short room code shown big on the host's screen plus a QR/link that pre-fills the code (Jackbox), private codes passed among friends (Among Us), and making the waiting lobby itself playable so people learn controls while waiting (Splatoon 3's lobby test range with damage-registering dummies). Teaching should happen through play, not text screens.

### Cited Findings
- Jackbox: players go to jackbox.tv in any browser and enter the room code shown on the host's screen; no app needed. Newer packs show a **QR code** that opens jackbox.tv with the room code pre-filled. — [Jackbox support: How do I join a game](https://support.jackboxgames.com/hc/en-us/articles/15794759479959-How-do-I-join-a-game); [Jackbox: How to play](https://www.jackboxgames.com/how-to-play) [primary]
- Jackbox controller works on "any device with a web browser supporting websockets and HTML 5." — [Nintendo eShop listing](https://ec.nintendo.com/apps/0100AE5003EE6000/US) [primary]
- Jackbox host options include hiding the room code until ready and starting games only from the controller. — [Jackbox Party Pack 8 streaming/moderation/accessibility features](https://jackboxgames.com/streaming-moderation-accessibility-features-jackbox-party-pack-eight) (summary only)
- Phones going to sleep can disconnect players; one hosting guide advises turning off auto-sleep or setting it ≥10 minutes. — [hosting guide blog](https://craig-edward-given.squarespace.com/blog/2020/4/29/hosting-amp-playing-jackbox-games-via-teleconferencing) [community]
- Among Us: each private game has a unique code players give to friends to join; lobbies 4–10 players; coverage credits simple, straightforward flow and minimalist "memeable" characters, plus pandemic timing and Twitch streamers (sodapoppin, xQc). — [Quartz](https://qz.com/1911718/how-among-us-became-a-global-video-game-phenomenon); [PC Gamer](https://www.pcgamer.com/how-among-us-became-so-popular); [CNBC](https://www.cnbc.com/2020/10/14/how-among-us-became-a-mega-hit-thanks-to-amazon-twitch.html) [secondary]
- Splatoon 3: the lobby test range is usable with your equipped weapon even while matchmaking; Squid Dummies register damage; online friends/teammates appear as holograms; Nintendo designed the lobby so players "can have fun even while waiting for the match to start." Fans invented their own lobby minigames to pass long waits. — [Inkipedia: Test range](https://splatoonwiki.org/wiki/Break_room) [community]; [Shacknews](https://shacknews.com/article/132026/splatoon-3-multiplayer-test-range-lobby); [Splatoon 3 official world page](https://splatoon.nintendo.com/en/world/); [Nintendo Ask the Developer Vol. 7 Ch. 3](https://www.nintendo.com/au/news-and-articles/ask-the-developer-vol-7-splatoon-3-chapter-3/); [GamesRadar](https://www.gamesradar.com/splatoon-3-fans-are-making-up-their-own-minigames-to-pass-the-queue-time)
- Brawl Stars' (pre-2024-update) new-player flow: a simple controls tutorial, then a battle against NPC bots, then the main lobby; Supercell later listed "improving the new player tutorial" as an update goal. — [MassivelyOP (2024)](https://massivelyop.com/2024/05/13/fight-or-kite-hey-now-youre-brawl-stars-get-your-game-on-go-play/); [Supercell: About the update](https://supercell.com/en/games/brawlstars/blog/game-updates/about-the-update-records-changes)
- Teaching through play: good level design is the tutorial (Super Metroid opening, Celeste introducing one concept per screen); first level should need only one simple mechanic; avoid pausing to explain button inputs — put the player in a situation where they must learn. — [Wayline: tutorials and level design](https://www.wayline.io/blog/tutorials-onboarding-level-design-player-success) [community]; [Game Developer: Disorder dev diary](https://gamedeveloper.com/design/disorder-dev-diary-2-to-teach)
- Local-multiplayer design goal of "as simple gameplay as possible, so that anyone can pick up a controller and start having fun after only a short introduction." — [Game Developer: Dashing Jerry – Goals and Gifs](https://www.gamedeveloper.com/design/dashing-jerry-goals-and-gifs)
- Character readability rule for selection: silhouettes should hint at source of power and role at a glance. — [Riot: Clarity in League](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/)

### Inferences
- **Join flow for Kaos Arena:** name entry → host gets a 4-letter code shown large + a shareable link that embeds the code (e.g., `/?oda=ABCD`) and a QR for in-person play; the friend opening the link should land directly on name entry with the code pre-filled (Jackbox QR model). Codes should avoid ambiguous letters for Turkish speakers (I/İ/ı, O/0). Remember the last name locally so rejoin/rematch is one tap.
- **Lobby = practice arena:** let players move, dash and hit a training dummy (with damage numbers) in the lobby while others join — this teaches controls without a tutorial (Splatoon model) and the first tap there doubles as the Web Audio unlock.
- **Minimal in-match teaching:** 2–3 contextual Turkish hints on the first match only (e.g., "Bayrağı al ve üssüne götür", an arrow to the enemy flag, a one-time dash prompt), shown as non-blocking overlays rather than a separate tutorial screen.
- **Character select:** each of the three characters (Kılıççı/Blade, Zincir/Chain, Toprak/Earth) needs a one-line role + 1–2 icon stats and a looping attack preview, since silhouette/role must read instantly; show who on each team picked what.
- Guard against phone-sleep disconnects: Screen Wake Lock API during matches and fast reconnect to the same seat (not sourced here; standard web API — verify support).

### Gaps
- No primary sources found on Fall Guys or Brawlhalla onboarding specifics, or on party-game first-session metrics (time-to-first-match targets).
- No data found on optimal room-code length/alphabet or link-vs-code join conversion rates.
- Brawl Stars' post-update tutorial details not confirmed.

---

## 4. Retention without progression: rematch flow, awards, variety, session shape

### Takeaway
Without accounts/unlocks, friend groups come back for short, high-variance rounds that produce stories ("screaming and laughing"), a frictionless rematch, and end-of-match recognition — especially funny/humiliating awards computed from simple stats (TowerFall's "Comeback King," "Steak in the Mouth"; XDefiant's playful end-match achievements). Match variants/settings (TowerFall "Variants") give variety cheaply. Hard retention data for these mechanics was not found.

### Cited Findings
- Post-match awards are a recognized multiplayer convention: awards at the end of a match that "may or may not have any gameplay consequence." — [Giant Bomb: Post Match Awards](https://giantbomb.com/wiki/Concepts/Post_Match_Awards)
- TowerFall's awards include "Comeback King/Queen/Kid" (win from a 0–4 deficit) and "Steak in the Mouth" (lose a winning point through a self-inflicted death). — [GameRevolution: TowerFall Ascension Awards List](https://www.gamerevolution.com/guides/65353-towerfall-ascension-awards-list)
- XDefiant's playful end-match achievements were praised as "both satisfying and demeaning," adding a surprise beyond the usual "who did best" stat screen; the reviewer hoped more games would copy it. — [Destructoid](https://www.destructoid.com/xdefiants-end-match-achievements-are-both-satisfying-and-demeaning/)
- Stat superlatives ("Most X") are easy to compute by sorting per-player stats by a column. — [awpy GitHub issue #151](https://www.github.com/pnxenopoulos/awpy/issues/151)
- Joke/consolation awards in party games (e.g., "Better Luck Next Time" for a negative score). — [Steam party-game achievements page](https://steamcommunity.com/id/BlightedTalon/stats/521350/achievements) (summary only) [community]
- TowerFall's appeal for local sessions credited to "Variants" (per-match parameters set before each match); designer framed it for the "intimate and frenetic experience" of friends clustered around the screen; Thorson said a local multiplayer game "would just lead to everyone screaming and laughing." — [Nintendo Life review](https://www.nintendolife.com/reviews/switch-eshop/towerfall) (summary only); [Game Developer: Road to the IGF – TowerFall](https://gamedeveloper.com/design/road-to-the-igf-matt-thorson-s-i-towerfall-ascension-i-); [Rolling Stone](https://www.rollingstone.com/culture/rs-gaming/maddy-thorson-towerfall-celeste-trans-stories-1234985446/)
- TowerFall's design achievement described as "instant readability coupled with hooky depth." — [Game Developer: The magic of TowerFall](https://www.gamedeveloper.com/design/the-magic-of-i-towerfall-i-depth-simplicity-community)
- Duck Game: "fast platforming and one shot kills, making rounds short and weapons dangerous." — [IGF: Duck Game](https://igf.com/duck-game)
- Among Us' social stickiness: simple rules that scale to groups, tense trust decisions, "memeable" characters. — [PC Gamer: board game in disguise](https://pcgamer.com/among-us-works-because-its-a-board-game-in-disguise); [UMBC Retriever](https://retriever.umbc.edu/?p=52205) [secondary]

### Inferences
- **End screen ("Rematch") should be one tap, same room, same teams by default** with a quick "takımları karıştır" (shuffle teams) toggle — shuffling keeps lopsided friend groups from quitting. Show a 5–10 s summary, then auto-return to the lobby-arena so nobody waits on a menu.
- **Awards from stats the server already has** (cheap): MVP (most flag points), "Bayrak Hırsızı" (most flag pickups), "Kamikaze" (most deaths / self-KO), "Duvar" (most damage taken), "Son Saniye" (capture in last 10 s), "Geri Dönüş" (comeback win), "Hiç Vuramadı" (lowest damage, joke). Mix serious and funny; give everyone at least one award so losers still get a moment.
- **Highlight moment:** a slow-mo/freeze replay of the winning capture or the last KO on the end screen is the Overwatch "Play of the Game" idea in miniature (not researched here; would need replay buffer — likely out of v1 scope; a still "moment card" is cheaper).
- **Session shape:** short matches (TowerFall/Duck Game short rounds) plus a "best of 3" option create the "one more" loop; persistent in-room scoreboard across rematches (session-only, no accounts) gives a mini-progression for the evening.
- **Variety without content cost:** TowerFall-style variants as lobby toggles (e.g., double speed, low HP / one-hit mode, no dash cooldown, sudden death timer) and 2–3 map layouts.

### Gaps
- No quantitative evidence found that post-match awards or rematch buttons improve retention/session length.
- No sourced data on ideal match length for friend-group mobile brawlers (Brawl Stars ~2–3 min matches is common knowledge but was not verified in this research).
- Overwatch "Play of the Game" design rationale not researched.
- No sources on Brawlhalla/Fall Guys custom-lobby retention practices.
