# Platform-Fighter and Team-Brawler Design: Movement, Kits, Defense, Balance

Scope note: research covers Brawlhalla, Rivals of Aether, Smash Bros. (Sakurai), TowerFall, Overwatch (hook/wall pitfalls) and Brawl Stars / Supercell balance practice. Roof Rage, Stick Fight and Duck Game were not covered (time budget). Frame numbers assume 60 fps (60 f = 1.0 s). Each inference is checked against the 4 buttons (jump, dash, attack, special) plus the left stick. Any idea that would need another button is flagged **[+BUTTON]**.

## 1. Movement tech that gives depth without extra buttons (dodges, wall jumps, fast fall, air control, recovery)

### Takeaway
The best-documented movement depth comes from rules on existing inputs, not from new buttons. Examples: one air dodge per airtime that resets on landing or getting hit, wall jumps that don't use up air jumps, a dodge that resets or speeds up when you land a hit, and a dodge that "layers" new uses such as catching projectiles or being cancelled. Brawlhalla's dodge cooldowns (1 s grounded, about 2.7 s airborne) are in the same range as Kaos Arena's 2.5 s dash recharge.

### Cited Findings
**Brawlhalla (community guide numbers; older patch values, so they may have drifted):**
- Jumps and recoveries:
  - Players get 2 air jumps before touching ground or a wall. Ground jumps and wall jumps don't count toward this limit.
  - A weapon "Recovery" move gives extra height. Each Recovery after the first in one airborne stretch becomes "Exhausted": less height, counts as an aerial jump, hits harder.
  - The cap is 3 aerial jumps or Recoveries in total before landing.
  - Getting hit while out of jumps grants one extra aerial jump.
  - Jumps have 2 frames of startup. Landing causes a 4-frame state where you can't act. — [Ludo.guide Brawlhalla advanced movement](https://www.ludo.guide/guide/brawlhalla/advanced-movement-recovery)
- Dodge types and frame data:
  - Dodge works in 8 directions or in place (spot dodge).
  - Invulnerability: directional air dodge 12 f (0.2 s), aerial spot dodge 20 f, grounded spot dodge 16 f (0.27 s), chase dodge 17 f (0.28 s).
  - Every dodge has 2 frames of startup and 0 frames of recovery. — [Ludo.guide](https://www.ludo.guide/guide/brawlhalla/advanced-movement-recovery)
- Dodge cooldowns:
  - Ground dodge: 60 f (1 s). Air dodge: 163 f (about 2.7 s).
  - Landing within 75 f of an air dodge sets the cooldown to 75 f (1.25 s). This rule doesn't apply to Gravity Cancels.
  - Missing an attack locks you out of dodging for 7 frames.
  - You can't dodge while on a wall. A dodge into a wall cancels but keeps momentum. — [Ludo.guide](https://www.ludo.guide/guide/brawlhalla/advanced-movement-recovery)
- Patch 2.71 "reduced and standardized all Dodge Cooldown while grounded to 60 frames." — [Brawlhalla Patch 2.71](https://www.brawlhalla.com/news/brawlhalla-patch-2-71)
- Patch 2.25: landing a hit lets you "speed dodge" even if your dodge is on cooldown. This can't lower an existing cooldown, and the forgiveness is limited to once per cooldown period. — [Brawlhalla Patch 2.25](https://www.brawlhalla.com/news/patch-2-25)
- Chase dodge: dodging immediately after landing an attack, in the same direction, keeps pressure on the opponent. — [Ludo.guide](https://www.ludo.guide/guide/brawlhalla/advanced-movement-recovery); [Wikipedia: Brawlhalla](https://en.wikipedia.org/wiki/Brawlhalla)
- Patch 2.77: Neutral + Dodge still performs a Spot Dodge, which "can now slide if input while moving". This is a context-sensitive dodge on one button. — [Brawlhalla Season 6 Update 2.77](https://www.brawlhalla.com/news/brawlhalla-season-6-update-2-77/)

**Super Smash Bros. (SmashWiki):**
- Ultimate allows only one air dodge (neutral or directional) per airtime, until the character lands, is hit, or grabs a ledge. — [SmashWiki: Air dodge](https://www.ssbwiki.com/Air_dodge)
- Ultimate air dodge types:
  - Neutral air dodge (no direction held): preserves momentum, 10 frames of landing lag.
  - Directional air dodge: propels the character, doesn't cause helplessness, gives less intangibility than the neutral version, and allows ledge grabs after frame 24. This makes it a recovery tool. — [SmashWiki: Air dodge](https://www.ssbwiki.com/Air_dodge)
- Ultimate "stales" repeated dodges:
  - A fully stale dodge starts intangibility 3 frames later.
  - Directional dodge distance drops by about 33% when fully stale.
  - For air dodges, staleness does not add ending lag. — [SmashWiki: Air dodge](https://www.ssbwiki.com/Air_dodge)
- Ultimate normalises air dodge durations so characters fall roughly the same distance while dodging. Faster fallers get shorter dodges. The stated intent is to discourage reckless or repeated use and reward timing. — [SmashWiki: Air dodge](https://www.ssbwiki.com/Air_dodge) (the page carries a cleanup tag; its numbers may contain inaccuracies)
- Air dodge history across the series: Melee left the character helpless after an air dodge, which enabled wavedash and wavelanding. Brawl made the character remain actionable after it. Smash 4 cut ending lag to 28–34 f. — [SmashWiki: Air dodge](https://www.ssbwiki.com/Air_dodge)

**Rivals of Aether (Dan Fornace):**
- Every character can wall-jump, even out of fall-through-platform drops. Only one wall jump is allowed until the character is hit or touches the ground. This prevents stalling while still giving recovery options. — [GameVerse interview with Dan Fornace](https://gameverse.com/?p=5504)
- Ledge grabs were removed because of stalling and ledge-camping in competitive Brawl. The goal was to stop off-stage stalling and keep the corner from being the safest place to be. — [GameVerse](https://gameverse.com/?p=5504)

**TowerFall (Maddy/Matt Thorson):**
- The dodge was designed to be "layered":
  - It starts as a platforming tool.
  - Players then discover it catches arrows and works as a parry.
  - Later they learn it can be cancelled to zip around the level.
  - Thorson: "I designed it to be layered", and "a lot of the depth is hidden." — [Game Developer: The magic of TowerFall](https://www.gamedeveloper.com/design/the-magic-of-i-towerfall-i-depth-simplicity-community)
- Arrow catching was added because "players weren't dodging enough, it wasn't important enough". It also tied dodging into the ammo/inventory system. — [Game Developer](https://www.gamedeveloper.com/design/the-magic-of-i-towerfall-i-depth-simplicity-community)
- Dodge cancels were held back from early players because "most players would cancel right there", which would have undercut the learning curve. Cooldown timing on cancels "begins to add to the yomi." — [Game Developer](https://www.gamedeveloper.com/design/the-magic-of-i-towerfall-i-depth-simplicity-community)
- The dodge has an invisible cooldown. A player landing on a dodging player can thwart the dodge. Cancelling the dodge (pressing dodge again) costs speed and the ability to catch arrows. — [Wikipedia: TowerFall](https://en.wikipedia.org/wiki/TowerFall); [Giant Bomb wiki](https://giantbomb.com/wiki/Games/TowerFall) (secondary sources)
- Actions share one button because they "are all tied to the same system", so players extrapolate new uses from the core rules. — [Game Developer](https://www.gamedeveloper.com/design/the-magic-of-i-towerfall-i-depth-simplicity-community)

### Inferences
- **Dash as the only defense.** Kaos Arena's single dash (0.4 s, 2.5 s recharge) is functionally Brawlhalla's air dodge: about 2.7 s cooldown, but with only 12–20 f (0.2–0.33 s) of invulnerability. Brawlhalla's ground dodge recharges in 1 s. A cheap, no-button refinement is a shorter recharge when the dash ends grounded, or a faster recharge on landing (Brawlhalla's 75-frame landing rule). This adds depth without slowing the "dash stays fast" feel.
- **Give the dash a defensive payoff.** If the dash has no invulnerability, players have no defense at all, since there is no block, parry or shield. TowerFall's lesson: if players aren't using the defensive tool enough, give it a reward. Options that need no button:
  - short i-frames at dash start (about 0.15–0.25 s by Brawlhalla's numbers), or
  - passing through or absorbing projectiles (a Toprakçı rock) during the dash.
- **Kılıççı's "refill dash on hit" already exists in Brawlhalla** as the speed/chase dodge granted by landing a hit (Patch 2.25). Brawlhalla limits it to once per cooldown period, and it can't erase an existing cooldown. Copying that limit prevents infinite lunge→dash→lunge chains.
- **Wall jump with an anti-stall limit (Rivals model)** suits a closed map with no ring-outs. It is triggered by pressing jump while touching a wall, so no button is needed. Allow one wall jump per airtime, reset on ground or on being hit. Brawlhalla also doesn't count wall jumps against the air-jump limit.
- **One dash per airtime, plus "getting hit refunds one air jump" (Brawlhalla).** Gives a hit player a way out without a defensive button.
- **Whiff penalty (Brawlhalla's 7-frame dodge lockout after a missed attack).** A tiny rule that makes the dash-cancel of attacks less abusable, with no extra input.
- **Directional vs neutral dash (Smash Ultimate / Brawlhalla).** Stick held means a travel dash. Stick neutral means a stationary "spot dash" with longer i-frames and no travel. This uses the existing stick and button. Caveat: on a virtual stick, "neutral" happens often when the thumb lifts, so accidental spot-dodges are a risk.
- **Hide depth in layers (TowerFall).** Teach the basic dash first, and let "dash-cancel attack" or "dash through a rock" be discovered later rather than tutorialized.

### Gaps
- Not researched this session: fast fall (stick down in air, Smash/Rivals), Brawlhalla's gravity cancel and wall-cling rules, Roof Rage, Stick Fight and Duck Game movement. These are commonly known mechanics, but no source was collected here.
- Brawlhalla numbers come from an older community guide plus patch notes from several seasons. Current live values were not verified.
- Brawl Stars movement and dodge design (top-down, mobile) was not researched.

## 2. Defensive options: shields, parries, dodges, "perfect dodge" rewards, armor; keeping fast offense in check; Brawlhalla's few-button model

### Takeaway
Rivals of Aether is the closest model to Kaos Arena's no-shield, no-grab design. It removed shields and grabs ("removed rock-paper-scissors") but kept one timed defensive option: a parry on the dodge button with a large reward. Without some defensive option tied to timing, offense has no counter except trading hits. Smash Ultimate counters defensive spam by staling dodges and by limiting them to one per airtime.

### Cited Findings
- Rivals of Aether design choices:
  - The engine focuses on offensive combat, which reduced Smash's defensive options.
  - Removing grabs (and then shields) was partly a scope decision, since sprite workload "becomes exponential based on the number of characters." Fornace: "We essentially removed rock-paper-scissors from a fighting game." — [GameVerse](https://gameverse.com/?p=5504)
- Rivals parry:
  - It grew out of a Smash-style spot dodge with stronger powershield effects.
  - Frame data: "2 startup frames, 8 active frames and 20 recovery frames across most the characters."
  - A successful parry grants invincibility, and the attacker suffers extra lag after their move.
  - Counterplay: bait parries with autocanceling aerials that weave away, or use jabs up close. A parried jab only carries lag if the combo is finished; Fornace calls jabs "low-risk, low-reward." — [GameVerse](https://gameverse.com/?p=5504)
- In 2014 the Rivals dodge button gained a standing function: a Parry that works as a stronger spot dodge. Parry is not a separate button. — [Videogames Uncovered interview](https://videogamesuncovered.com/?p=27146)
- In Rivals, attacks can only be blocked by a timed parry. — [Wikipedia: Rivals of Aether](https://en.wikipedia.org/wiki/Rivals_of_Aether)
- A player feedback post (fan opinion, not developer) argues the parry made sense in Rivals 1 "because offense was dominant" but conflicts with Rivals 2's design. — [Rivals 2 Nolt board](https://rivals-of-aether-ii-launch.nolt.io/1719)
- Smash Ultimate's anti-spam rules: dodge staling (later intangibility and reduced distance) and one air dodge per airtime. — [SmashWiki: Air dodge](https://www.ssbwiki.com/Air_dodge)
- TowerFall's dodge doubles as a parry (it catches arrows), so movement and defense share one button. — [Game Developer](https://www.gamedeveloper.com/design/the-magic-of-i-towerfall-i-depth-simplicity-community)
- Sakurai (GDC 2004) on risk and return: knowing counter moves to enemy attacks is the key to earning the reward. — [Game Developer: Postcard from GDC 2004](https://gamedeveloper.com/marketing/postcard-from-the-gdc-2004-masahiro-sakurai-on-risk-and-reward)
- Sakurai's Creating Games video on risk and reward calls the "process of taking risks and earning rewards" the core "game essence." — [Nintendo Life](https://nintendolife.com/news/2022/08/video-masahiro-sakurai-breaks-down-risk-and-reward-in-games)
- How Brawlhalla fits its moves on few buttons:
  - Signature attacks are performed as neutral, side or down + heavy (nSig/sSig/dSig).
  - They push enemies far away, so they are not ideal for combos. — [Charlie Intel combo guide](https://charlieintel.com/brawlhalla-combos-guide-all-weapon-combos-notations/199794)
  - When signatures were introduced (Alpha v0.1.0), each Legend had only one signature per weapon, performed as a neutral heavy. — [Brawlhalla wiki: Unused signatures](https://brawlhalla.wiki.gg/wiki/Unused_Content/Signature_Attacks)

### Inferences
- **Kaos Arena currently has fewer defensive options than Rivals 1** (no parry, only a dash). Rivals shows that offense-first design works when there is at least one timed, rewarding defensive answer. Candidates that need no extra button:
  1. **Stationary dash = parry/spot dodge (Rivals model):** dash with the stick neutral. Brief 0.13 s active window, as in Rivals' 8 f, plus about 0.33 s recovery on a whiff. On success, refund the dash and make the attacker suffer extra lag. Risk: accidental neutral input on a virtual stick. A deadzone or "release then tap" rule could mitigate it.
  2. **"Perfect dash" reward:** dashing through an attack or projectile within its first few frames refunds the dash or gives a short speed buff. This adds no input and fits a "fast but readable" feel.
  3. **Rock catch:** dashing through a Toprakçı rock absorbs it, a TowerFall-style counter specifically for ranged spam.
- **Anti-spam:** if the dash gains i-frames, also add Ultimate-style staling (later i-frames on repeated dashes) or limit it to one per airtime. Otherwise defense will dominate.
- **Armor:** no source collected this session on super armor. Brief armor on the Kılıççı lunge would be a no-button option, but it would compound his already strong kit.

### Gaps
- Not found: an official Blue Mammoth interview on why signatures use direction + heavy. Only community-wiki descriptions exist.
- Not checked: whether Sakurai's Creating Games channel has an episode specifically on shields, dodges or invincibility. Searches only surfaced the risk/reward episode.
- Not verified this session: Brawlhalla's full button list (Light, Heavy, Jump, Dodge, Throw/Pickup + direction is commonly cited but unsourced here).
- Smash Ultimate perfect shield / parry frame data was not collected.

## 3. Character kit design: roles, counterplay, weaknesses, cooldown vs meter, number of moves, directional variants

### Takeaway
Rivals and Smash build kits from a few interlocking mechanics per character, multiplied by direction × button. Kaos Arena's "attack aims at the stick direction" removes that multiplier, so variety must come from context instead: grounded vs air, moving vs still, tap vs hold, or hit-confirm follow-ups. TowerFall warns that class abilities can dilute a finely tuned core, so every class power needs a defined counter.

### Cited Findings
- Smash avoids complicated inputs by making all special moves simple "direction + button" inputs. — [TV Tropes: Masahiro Sakurai](https://tvtropes.org/pmwiki/pmwiki.php/Creator/MasahiroSakurai) (secondary source)
- Sakurai has said complicated controls are the greatest shortcoming of fighting games. He regretted that Melee's complexity made it a "Smash Bros. game for hardcore fighting fans." — reported in [Siliconera](https://www.siliconera.com/super-smash-bros-director-finding-balance-fun-complexity/) / [Nintendo Life 2018](https://www.nintendolife.com/news/2018/07/masahiro_sakurai_isnt_concerned_about_competitive_aspect_of_super_smash_bros) (search summaries; the exact quote was not pinned to one of these pages)
- Sakurai: making games everyone can play doesn't mean making simple games, and simpler doesn't mean easier. — [Nintendo Everything](https://nintendoeverything.com/sakurai-simpler-doesnt-mean-easier-competitive-games); [Iwata Asks: Brawl, For First-time Gamers](https://www.nintendo.co.uk/Iwata-Asks/Iwata-Asks-Super-Smash-Bros-Brawl/Volume-2-For-First-time-Gamers/2-For-First-time-Gamers/2-For-First-time-Gamers-208214.html)
- Sakurai made a Creating Games video on the potential of a single button, describing distilling controls down to one button as the simplest approach. — [GoNintendo](https://www.gonintendo.com/contents/14058-sakurai-s-latest-video-covers-the-potential-of-a-single-button)
- In Smash, Ryu's Shoryuken command input is slightly stronger than the simple input. This is a pattern for rewarding harder execution without requiring it. — search summary of [TV Tropes: Sakurai](https://tvtropes.org/pmwiki/pmwiki.php/Creator/MasahiroSakurai)
- Rivals kits:
  - Movesets are designed first, with "a few interlocking mechanics per character." Visuals are then designed to match, and attacks and specials are considered as a whole.
  - Inspiration came from outside fighting games, e.g. Wrastor's gust from League of Legends' Galio. — [GameVerse](https://gameverse.com/?p=5504)
- TowerFall characters are cosmetic. Class-based abilities were tried but "dilut[ed] the design", because everything was "tuned so specifically." — [Game Developer](https://www.gamedeveloper.com/design/the-magic-of-i-towerfall-i-depth-simplicity-community)
- Brawlhalla's signatures differ by neutral, side or down direction. — [Charlie Intel](https://charlieintel.com/brawlhalla-combos-guide-all-weapon-combos-notations/199794)

### Inferences
- **Directional variants conflict with stick-aimed attacks.** In Kaos Arena the stick is both movement and aim, so Brawlhalla/Smash-style "down + special = different move" would collide with aiming. No-button alternatives:
  - grounded vs airborne version of the special (e.g. Zincirci's hook pulls the enemy when grounded and pulls self when airborne);
  - tap vs hold (hold = charged or longer-range variant) **[no extra button, but adds hold-timing complexity on touch]**;
  - "attack during dash" as a distinct dash-attack, a context variant used by Brawlhalla's moving signatures.
- **Move count.** Rivals' "few interlocking mechanics" and Brawlhalla's original "one signature per weapon" suggest 3–5 distinct actions per character is enough when they interlock. For example: a combo of N hits, one special, one dash-attack, and an aerial version of the attack.
- **Clear weaknesses (pattern, not sourced data):**
  - Zincirci: medium range, slow recovery after the hook.
  - Toprakçı: lowest HP, weak up close.
  - Kılıççı: fastest, strong burst but needs to commit (lunge recovery).
  - Each should be readable on screen. TowerFall added trails for readability of fast play (see Q4).
- **Cooldown vs meter:** no first-party source was collected. See Gaps.

### Gaps
- Not researched: Brawl Stars' "super charged by dealing damage" meter vs Overwatch-style cooldowns. Brawl Stars supers charge from landing hits (widely known), but no source was collected this session.
- No developer statement found on an ideal number of moves per character.

## 4. Balance practices: frame data, TTK, telemetry, playtesting, preventing one dominant character, ranged vs melee

### Takeaway
Supercell-style balancing tracks use rate (meta health and overpowered picks) plus win rate (to spot under-used "sleeper" options), and reportedly match duration. Low-use, high-win specialists are treated differently from high-use, solid-win dominators. Indie platform-fighter devs rely heavily on in-person playtesting and readability fixes.

### Cited Findings
- Clash Royale's balance lead: balancing "is mostly looking at use rates and win rates". Use rates show the state of the metagame and suggest what is overpowered. Win rates can expose "sleeper" cards. The article is from 2017 and covers a sister game. — [Game Developer: Clash Royale balancing](https://www.gamedeveloper.com/design/-i-clash-royale-i-s-card-balancing-guru-leans-less-on-metrics-more-on-design-intuition)
- A news site reports Supercell says Brawl Stars changes will be guided by match duration, win-rate spread and in-game telemetry rather than short-term trends. This is secondhand, from a low-confidence domain. — [thisiscolossal (old.)](https://old.thisiscolossal.com/brawl-stars-latest-balance-changes-what-you-need-to-know)
- A community guide: a 76% win rate on 1% use is a low-sample specialist, a different kind of threat from a high-use brawler with a solid win rate. — [Timesaver.gg Brawl Ball guide, Aug 2026](https://timesaver.gg/blog/brawl-stars-best-brawlers-brawl-ball-august-2026)
- Brawl Stars matchmaking by trophies (similar skill) softens the impact of power imbalances. — [Medium: Brawl Stars, Is It Balanced?](https://medium.com/game-design-fundamentals/brawl-stars-is-it-balanced-24624201d7b7)
- Supercell patches frequently in small numeric steps (e.g. one brawler's damage reduced 2000 → 1800). — search summary of Supercell release notes, e.g. [Brawl Stars release notes Oct 2025](https://supercell.com/en/games/brawlstars/blog/game-updates/release-notes-october-2025) (the exact page for this example was not verified)
- TowerFall's balance and playtesting:
  - Thorson playtests locally with many people and watches how they "react to things."
  - Fast play hurt spectator readability, so trails were added "to make it more readable."
  - The goal was to "be fun casually, but also be very well balanced." — [Game Developer](https://www.gamedeveloper.com/design/the-magic-of-i-towerfall-i-depth-simplicity-community)
- TowerFall adds drawbacks for imprecise play, which keeps advanced and less skilled players closer to parity (secondary analysis). — [Zero's a Life blog](https://zerosalife.github.io/blog/2014/10/18/play-balance-for-party-vs-in-depth-fighting-games)
- Rivals planned about a year of post-launch support with "a couple of balance passes." — [GameVerse](https://gameverse.com/?p=5504)
- Overwatch's Roadhog changes were to be adjusted "after reviewing performance data," i.e. telemetry-driven iteration. — [PC Gamer](https://pcgamer.com/overwatch-heavyweight-roadhogs-hook-is-finally-getting-fixed)
- Frame data as a tuning language: Rivals parry 2/8/20 f; Brawlhalla dodge i-frames 12–20 f with 2 f startup; Ultimate air dodges normalised by fall distance. — [GameVerse](https://gameverse.com/?p=5504); [Ludo.guide](https://www.ludo.guide/guide/brawlhalla/advanced-movement-recovery); [SmashWiki](https://www.ssbwiki.com/Air_dodge)

### Inferences
- **With only 3 characters, use rate is the most sensitive dominance signal.** Baseline is 33% each, so a character at 50%+ of picks is a red flag even at a 50% win rate. Log per-match:
  - character picks per team,
  - flag captures by carrier character,
  - kills and damage by source (combo, special, bleed tick, rock),
  - deaths by cause,
  - dash uses and dash-through-hit rates.
- **Tune in frames.** Express attack startup, active and recovery, dash i-frames and cooldowns in frames (or ms) in one tuning table. The 1.5× slow-down already applied to attacks fits this.
- **Ranged vs melee in a closed 2D arena (no sourced data):**
  - Common levers: projectile travel time, limited ammo or cooldown, projectiles blockable by terrain or catchable by dash (TowerFall model), and gap-closers on melee (Kılıççı lunge, Zincirci hook).
  - Toprakçı's 85 HP is the classic "glass ranged" trade-off.
- **TTK:** no sourced targets. With 2 s respawns and CTF, TTK should probably be longer than the respawn time so fights and flag carries are contestable. This is an inference only.

### Gaps
- No sourced TTK or damage targets for team platform brawlers. No public Brawl Stars or Brawlhalla telemetry thresholds (e.g. "win rate band 45–55%") were found.
- No first-party Supercell statement of Brawl Stars balance philosophy was found. The cited claim is secondhand.
- Not researched: how Brawlhalla patch notes justify specific nerfs (e.g. the 8.09 balance preview exists but was not read).

## 5. Pitfalls: damage-over-time, pulls/hooks, walls and terrain creation

### Takeaway
Overwatch's Roadhog hook is the canonical "frustrating hook." Blizzard repeatedly added line-of-sight checks, a mid-pull break, a cap on lateral pull and reduced impact damage, and in Overwatch 2 moved away from guaranteed hook-to-kill combos. Mei's Ice Wall shows that terrain-creation abilities cause exploit and collision bugs (reaching unintended places, not blocking reliably) and long-running "too long / too strong" complaints. No good sources were found on DoT pitfalls.

### Cited Findings
- Roadhog's hook was long considered one of Overwatch's most frustrating things to be caught by. The 2017 "Hook 2.0" fix (principal designer Geoff Goodman):
  - moved the line-of-sight check to Roadhog's position, so he can't hook targets he can't see;
  - added a second check while the target is hooked, which breaks the hook if it fails;
  - added "a cap on how far 'to the side' you can be pulled". — [PC Gamer](https://pcgamer.com/overwatch-heavyweight-roadhogs-hook-is-finally-getting-fixed); [GamingBolt](https://gamingbolt.com/overwatch-designer-details-fixes-for-roadhogs-hook); [GamesRadar](https://www.gamesradar.com/overwatch-is-nerfing-roadhogs-hook-in-the-latest-update)
- PTR testers quickly found edge cases, and player reaction was negative. Goodman said Roadhog would likely be weaker afterward. — [Kotaku](https://kotaku.com/overwatch-players-are-already-salty-about-roadhogs-new-1790900982)
- Overwatch 2 cut Chain Hook impact damage from 30 to 5, leaving squishy heroes less vulnerable to the follow-up shot. The game explicitly questioned whether one-shot kills belong, starting with Roadhog. — [PC Gamer: OW2 one-shot kills](https://www.pcgamer.com/overwatch-2-is-questioning-if-one-shot-kills-belong-starting-with-roadhog)
- A later Roadhog rework (2026, per the source) says the hook-combo satisfaction comes at a cost: Roadhog "doesn't help the team get space". It replaces the hook combo feeling with a new ability, Trash Compactor. — [esports.gg Roadhog rework interview](https://esports.gg/interviews/overwatch/overwatch-roadhog-rework-interview/) (timing and season labels not independently verified)
- Lead designer framing: Roadhog changes reflect "defensive not offensive capabilities." — [PC Gamer](https://pcgamer.com/roadhog-changes-reflect-defensive-not-offensive-capabilities-says-overwatch-lead-designer)
- Mei's Ice Wall:
  - Blizzard temporarily disabled Mei in Overwatch 2 after Ice Wall bugs let players reach unintended locations, e.g. placing the wall at her feet and phasing through it. — [GameSpot](https://www.gamespot.com/articles/overwatch-2-temporarily-removes-mei-following-ice-wall-bug/1100-6508773)
  - Players also reported the wall failing to block attacks consistently and players falling through it. — [GameSpot](https://www.gamespot.com/articles/overwatch-2-players-speak-out-over-meis-broken-ice-wall-ability/1100-6508719/)
  - A patch changed how ground-targeted abilities are aimed, making the wall harder to place. — [Dexerto](https://www.dexerto.com/overwatch/overwatch-september-17-update-seems-to-have-broken-meis-ice-wall-1037447)
  - Fan proposals (not developer statements) to weaken the wall included cutting health from 400 to 300 or duration from 5 s to 3.5 s. — [Blizzard forums: "Mei ice wall is a balance problem"](https://us.forums.blizzard.com/en/overwatch/t/mei-ice-wall-is-a-balance-problem/452948)

### Inferences
- **Zincirci hook checklist (from the Roadhog history):**
  - Require line of sight from Zincirci, not from the chain tip.
  - Break the pull if terrain or a wall interrupts it, including Toprakçı's wall.
  - Cap lateral or around-corner pulls.
  - Keep hook impact damage low.
  - Don't let hook → full 3-hit combo be guaranteed. Leave a short window (e.g. end hitstun a few frames before the combo can connect) in which the pulled player can dash out.
  - In CTF, a hook that yanks a flag carrier is high-value, so consider whether a hooked carrier drops the flag. This is a design decision; no source.
- **Toprakçı wall checklist (Mei lessons):**
  - Make the wall unable to trap players inside geometry or push them through one-way platforms.
  - Spawn validation should reject placement overlapping players or flags.
  - A 4 s, fully blocking wall in narrow CTF chokepoints may repeat Mei's "too long or strong" complaints. Options: wall HP (destructible by attacks), shorter duration, or a cap on wall size relative to corridor height.
  - Decide explicitly whether allies pass through it.
- **Bleed (no source; reasoning only):**
  - 15% max HP over 5 s scales hardest against high-HP targets. Against Toprakçı (85 HP) it is about 12.75 damage.
  - With 2 s respawns, DoT kill credit and post-death ticks need clear feedback (tick numbers, a status icon).
  - Lunge + bleed + dash refill stacks reward on one input. Watch the use rate on Kılıççı.

### Gaps
- No developer-sourced material found on DoT design pitfalls (e.g. kill-credit confusion, anti-healing interactions, readability). This needs more research.
- No developer statement on Mei's wall duration or health tuning was found. Only fan forum proposals.
- Hook/pull design in 2D platform fighters (e.g. tether grabs) was not researched.

## 6. What Sakurai, Dan Fornace and Blue Mammoth have said publicly

### Takeaway
- Sakurai: accessibility via direction + button inputs, and "simpler doesn't mean easier."
- Fornace: offense-first design; removing shields, grabs and ledges to fight stalling and scope; a parry on the dodge button.
- Blue Mammoth: almost no primary design commentary surfaced. Their philosophy has to be read from patch notes (standardized dodge cooldowns, forgiving speed dodge on hit).

### Cited Findings
- **Sakurai:**
  - direction + button specials ([TV Tropes](https://tvtropes.org/pmwiki/pmwiki.php/Creator/MasahiroSakurai));
  - complicated controls as fighting games' greatest shortcoming, and regret over Melee's complexity ([Siliconera](https://www.siliconera.com/super-smash-bros-director-finding-balance-fun-complexity/));
  - "simpler doesn't mean easier" ([Nintendo Everything](https://nintendoeverything.com/sakurai-simpler-doesnt-mean-easier-competitive-games));
  - a one-button video ([GoNintendo](https://www.gonintendo.com/contents/14058-sakurai-s-latest-video-covers-the-potential-of-a-single-button));
  - risk/reward as the core of games ([Nintendo Life](https://nintendolife.com/news/2022/08/video-masahiro-sakurai-breaks-down-risk-and-reward-in-games); [GDC 2004 postcard](https://gamedeveloper.com/marketing/postcard-from-the-gdc-2004-masahiro-sakurai-on-risk-and-reward)).
- **Dan Fornace:** offense focus; parry with 2/8/20 frame data; removed ledge grab; one wall jump per airtime; "removed rock-paper-scissors"; few interlocking mechanics per character. — [GameVerse](https://gameverse.com/?p=5504); [VGU](https://videogamesuncovered.com/?p=27146)
- A December 2025 Software Engineering Daily episode features Fornace on Rivals of Aether 2 development. Its content on parry and defense was not reviewed. — [SE Daily](https://softwareengineeringdaily.com/2025/12/16/rivals-of-aether-with-dan-fornace/)
- An NME headline reports Fornace is "done with making fighting games for newcomers." The article body was not read. — [NME](https://www.nme.com/news/rivals-of-aether-creator-dan-fornace-is-done-with-making-fighting-games-for-newcomers-2973032)
- **Blue Mammoth:**
  - Creative Director Matt Woomer's interview covers community, VFX and tools, not signature design ([MMOBomb](https://mmobomb.com/interview-community-creativity-drive-brawlhallas-development)).
  - Patch notes standardized grounded dodge cooldown to 60 f ([2.71](https://www.brawlhalla.com/news/brawlhalla-patch-2-71)).
  - Landing a hit grants a speed dodge even on cooldown, once per cooldown period ([2.25](https://www.brawlhalla.com/news/patch-2-25)).
  - Spot dodge can slide when input while moving ([2.77](https://www.brawlhalla.com/news/brawlhalla-season-6-update-2-77/)).

### Inferences
- A combined philosophy for a 4-button phone game:
  - Sakurai-style simple input with hidden depth (TowerFall layering).
  - A Rivals-style single timed defensive option on an existing button.
  - Brawlhalla-style generous, standardized dodge timers that reward landing hits.

### Gaps
- No primary Blue Mammoth design talk or blog found on signatures, dodges or balance philosophy.
- No transcripts were read for Sakurai Creating Games episodes on specific topics (hitstop, invincibility, character weaknesses). Coverage here relies on news summaries.
- The SE Daily 2025 transcript ([txt](https://softwareengineeringdaily.com/wp-content/uploads/2025/12/SED1853-Aether-Studios.txt)) may contain Rivals 2 defensive-design reasoning but was not read.
