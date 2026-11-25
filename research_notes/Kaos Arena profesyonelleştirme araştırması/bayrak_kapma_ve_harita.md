# Capture-the-Flag Mode Design and 2D/Arena Map Design for Small-Team Action Games

Scope note: These notes cover rules and numbers from shipped games, map-design guidance and objective UI, applied to a 2D side-view 3v3 phone brawler. Several primary pages could not be fetched: the Valve Developer Wiki (403), Splatoon Wiki (403), Overwatch and Brawl Stars Fandom (402), and the PC Gamer Overwatch CTF article (body truncated). For those I relied on search-result snippets and say so inline. The best 2D-specific primary sources were the **Teeworlds server source code** (2D side-view CTF) and the **Soldat community wiki** (2D side-view CTF whose competitive format is 3v3).

---

## 1. CTF rule variants in shipped games (return timers, carrier penalties and buffs, "own flag home to score", overtime and sudden death, respawn, match length)

### Takeaway
Shipped games split on two choices: whether your own flag must be home to score, and how a dropped flag returns (timer, touch, or a stand-on channel). Most dropped-flag auto-return timers fall between 30 and 60 s. Halo raised its Big Team Battle return time (40 to 60 s) to create more fights around a loose flag, and Overwatch added pickup and return delays for the same reason. Kaos Arena's 8 s auto-return plus instant touch-return is far shorter than any reference game and skips the "fight over the loose flag" moment.

### Cited Findings

**Teeworlds (2D side-view, closest analogue). Read directly from server source:**
- A dropped flag auto-returns after **30 s**: `if(Server()->Tick() > m_DropTick + Server()->TickSpeed()*30)`. The timer pauses while the game is paused, and the flag resets at once if it touches a death tile or leaves the game layer — [Teeworlds flag.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/entities/flag.cpp)
- **Your own flag MUST be home (on its stand) to score.** Verified verbatim in the source: `if(m_apFlags[fi^1] && m_apFlags[fi^1]->IsAtStand())` followed by `if(distance(F->GetPos(), m_apFlags[fi^1]->GetPos()) < CFlag::ms_PhysSize + CCharacter::ms_PhysSize)` → `// CAPTURE! \o/`. Here `fi^1` is the carrier's own team flag. So the capture point is your own flag sitting on its stand, which is the classic flag-home rule — [Teeworlds ctf.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/gamemodes/ctf.cpp)
- Scoring: a capture gives the team **+100** and the carrier **+5**. Grabbing the enemy flag from its stand gives the team **+1** and the grabber **+1**. Returning your own dropped flag by touch gives **+1**. A kill gives **+1** — [Teeworlds ctf.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/gamemodes/ctf.cpp)
- **Touch-return is instant.** Touching your own dropped flag returns it immediately, and touching it while it is on its stand does nothing. Touching any flag also requires an unobstructed line of sight (`IntersectLine`), which stops grabs through walls or platforms — [Teeworlds ctf.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/gamemodes/ctf.cpp)
- No carrier speed, health or other modifiers exist in the CTF gamemode. The carrier just drops the flag on death — [Teeworlds ctf.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/gamemodes/ctf.cpp)
- Win check: a score limit and/or a time limit in minutes. If the score is tied at the time limit, **sudden death** starts and ends when the capture counts (`score/100`) differ, so grab points do not break ties — [Teeworlds ctf.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/gamemodes/ctf.cpp)
- After a capture, **both flags reset** — [Teeworlds ctf.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/gamemodes/ctf.cpp)

**Soldat (2D side-view; competitive "gathers" are 3v3):**
- Gather settings: **3v3** with randomized teams, best of 3 maps, **10 min time limit per map**, **3–5 s respawn**, **capture limit 10**, bonuses disabled. Games are "solely decided by cap difference" — [Soldat wiki CTF tutorial](https://wiki.soldat.pl/index.php/Soldat's_Comprehensive_Competitive_CTF_Tutorial)
- The flag can be thrown (default W+S) and usually falls where the carrier dies — [Soldat wiki CTF tutorial](https://wiki.soldat.pl/index.php/Soldat's_Comprehensive_Competitive_CTF_Tutorial)
- I found no Soldat return-timer value (see Gaps).

**Team Fortress 2:**
- Default capture limit is **3**. **The capturing team does not need its own Intelligence home** — [TF2 Wiki: Capture the Flag](https://wiki.teamfortress.com/wiki/Capture_the_Flag)
- A dropped Intelligence returns after **60 s by default** if no ally picks it up. If an ally picks it up and drops it again, the timer resets. Enemies can re-take it, so the team must defend the dropped intel. **The owning team cannot return it by touch**; only the timer (or map hazards the mapper adds) returns it — [TF2 Wiki: Capture the Flag](https://wiki.teamfortress.com/wiki/Capture_the_Flag)
- Map-level variation: one search snippet suggests ctf_2fort effectively uses about 30 s, ctf_landfall raised its return to 35 s, and an early Wildfire alpha used 20 s. The Valve Developer Wiki reportedly says the return-timer animation breaks below 30 s (snippet only; the page returned 403) — [Valve Developer Wiki: TF2/Flag Game Types](https://developer.valvesoftware.com/wiki/TF2/Flag_Game_Types)
- Carrier restrictions: no teleporters, no ÜberCharge, no Bonk, no Rocket or Sticky Jumper, no cloak or disguise. The intel drops on entering resupply. A Scout drops it when phasing. **Carriers are visible through walls via a health-based glow.** The wiki lists no carrier speed change — [TF2 Wiki: Capture the Flag](https://wiki.teamfortress.com/wiki/Capture_the_Flag)
- Capture reward: the **capturing team gets 10 s of Crit boost** (added 13 Aug 2009; server-configurable via `tf_ctf_bonus_time`). Since Mar 2008, the player who stole the intel is also credited if a teammate captures it — [TF2 Wiki: Capture the Flag](https://wiki.teamfortress.com/wiki/Capture_the_Flag)
- End of time: if an Intelligence is still in play, **Overtime** runs until both are secured. Otherwise a tie goes to **Sudden Death**, and since an Oct 2007 pre-release change that only happens if both flags are home — [TF2 Wiki: Capture the Flag](https://wiki.teamfortress.com/wiki/Capture_the_Flag)

**Halo series:**
- The default score to win is **3 captures**: CE CTF, Halo 2 and Halo 3 Multi Flag all use 3. Halo Infinite Ranked has "3 Captures" and "5 Captures" variants with friendly fire **on** and the **motion tracker off** — [Halopedia: Capture the Flag](https://www.halopedia.org/Capture_the_Flag)
- The flag-home rule varies by variant. **Halo CE CTF Pro** says "your flag must be at home to score", and **Halo 2 CTF Classic** says "flag must be home to score, flag may be returned". **Halo 5 CTF HCS** has flag-at-home and proximity return both enabled, while **HCS Time Return** disables both, so the flag only returns on a timer — [Halopedia: Capture the Flag](https://www.halopedia.org/Capture_the_Flag)
- Carrier penalties: the carrier **cannot fire weapons but can melee with the flag**, which one-hit kills a fully shielded player in most titles but not in CE or Infinite. **In Halo 4 the carrier cannot drop the flag**. Respawns are "commonly longer in CTF than in Slayer" — [Halopedia: Capture the Flag](https://www.halopedia.org/Capture_the_Flag)
- Carrying the flag slows the player. Players used to drop and re-grab the flag to dodge the slowdown. **Halo: Reach countered this by restoring full speed only after a short delay after a drop**, and Halo 4 removed dropping entirely (search snippet) — [Halopedia: Flag dropping](https://halopedia.org/Flag_dropping)
- Return and reset times: Halo Infinite BTB "**Flag Return Time has been increased from 40 seconds to 60 seconds**", explicitly to add "more exciting gameplay moments when both teams are battling around a pulled Flag" (search snippet) — [Halo Waypoint: BTB update](https://www.halowaypoint.com/news/btb-update)
- A Big CTF changelog lists "**15 second Flag Return and 30 second Flag Reset**". In Halo terminology, *return* is the proximity or stand-on time and *reset* is the idle auto-return; the title is unclear (search snippet) — [Halopedia: Big Team Battle](https://www.halopedia.org/Big_Team_Battle)
- HCS tournament settings: **15 s flag reset** in Halo 2: Anniversary and **30 s automatic reset** in Halo 5 (search snippet) — [Halopedia: Halo Championship Series](https://www.halopedia.org/Halo_Championship_Series)
- Overtime: a tie at the time limit "may enter overtime" and the next score wins. If a team holds the enemy flag at the end, the game may go to sudden death — [Halopedia: Capture the Flag](https://www.halopedia.org/Capture_the_Flag)
- **Halo Infinite, 5 Apr 2022:** Sudden Death now starts only if time expires **and** a flag that could change the outcome is away from base. The timer **pauses while that flag is contested** and resets if it is picked up again. Sudden Death ends once every outcome-affecting flag is back — [Player.One](https://www.player.one/halo-infinite-april-5-update-changes-sudden-death-rules-ctf-146701)
- Round-based one-flag variants: CE Assault alternates offense and defense **every 2 minutes**, with 5 assaults to win. Halo 2 One Flag uses **3-minute rounds** (Fast: **2-minute**), first to 3 — [Halopedia: Capture the Flag](https://www.halopedia.org/Capture_the_Flag)

**Overwatch CTF (2017 "Capture the Rooster", 2018 rework):**
- The 2017 version required standing on the point for a set time before receiving the flag. It was criticized for stalemates and tiny maps. Matches were **7 minutes** with no further rounds, and the pickup timer reset on each hit, which made grabs "nearly impossible" (search snippets) — [Twinfinite](https://twinfinite.net/features/changes-overwatchs-capture-the-flag-mode-needs/)
- 2018 rework rules:
  - **Pickup is instant**, but a dropped flag cannot be grabbed by anyone for **5 s**.
  - A carrier who reaches base must **stand on their flag for 4 more seconds** to score.
  - **Mobility abilities drop the flag** (D.Va boosters, Tracer blink, Winston leap).
  - **Sudden death** moves both flags out of the bases, closer together.
  - Kotaku: "timers create fights", and failed grabs now lead to skirmishes over the loose flag.
  - The new map, Ayutthaya, puts the bases facing each other across a small courtyard.
  - The mode "can still stall", but now tends to produce at least one capture or a tense sudden death.

  [Kotaku](https://kotaku.com/overwatchs-new-ctf-map-is-a-big-improvement-1822886612)
- Sudden death was added to remove draws (search snippet) — [Twinfinite](https://twinfinite.net/features/changes-overwatchs-capture-the-flag-mode-needs/)

**Other CTF implementations (return-timer reference points):**
- Ballistica / BombSquad, a mobile party brawler: CTF defaults are "Flag Idle Return Time" **30 s** (minimum 5 s) and "Flag Touch Return Time" **0** (instant touch return) — [Ballistica docs](https://docs.ballistica.net/api7/bastd/game/capturetheflag.html)
- Fortnite UEFN's official CTF tutorial example uses a **10 s** return for an unclaimed dropped flag (search snippet) — [Epic UEFN docs](https://dev.epicgames.com/documentation/en-us/fortnite/capture-the-flag-5-set-up-flag-mechanics-in-unreal-editor-for-fortnite)
- In Battlefield, a dropped flag has a timer that resets if it is picked up, and standing near the flag returns it **much faster than waiting for the auto-return** (search snippet) — [Battlefield wiki](https://battlefield.fandom.com/wiki/Capture_the_Flag)
- AG Mod X (Half-Life): `sv_ag_ctf_flag_resettime 30` — [AGMODX docs](https://rtxa.github.io/agmodx/docs/gamemodes/ctf)
- Odamex offers a server option that **requires manual return to the pedestal** — [Odamex wiki](https://odamex.net/wiki/Ctf_flagtimeout)

**Small-team objective modes (non-CTF but relevant):**
- Brawl Stars **Gem Grab**, 3v3: a team holding **10+ gems for 15 s** wins. The countdown stops and resets if a team drops below 10, for example when a gem carrier is defeated and drops gems. Sources disagree slightly (16 s or 18 s in older or other descriptions) — [Brawl Stars Wiki](https://brawlstars.fandom.com/wiki/Gem_Grab); [Pocket Gamer](https://www.pocketgamer.com/brawl-stars/brawl-stars-cheats-and-tips-everything-you-need-to-know-about-gem-grab-mode)
- Brawl Stars **Brawl Ball**, 3v3: **first to 2 goals** wins. If tied when time expires, overtime **removes obstacles and grass** and the next goal wins. Sources disagree on whether overtime is time-limited (1 min, then a draw) — [Gamewith](https://gamewith.net/brawlstars/article/show/2128); [Sportskeeda](https://sportskeeda.com/esports/welcome-to-brawl-stars); [Game8](https://game8.co/games/Brawl-Stars/archives/322119)
- Splatoon **Rainmaker**, 4v4: the objective starts **shielded in the center** and must be broken before pickup, and the team that breaks the shield gets an ink burst to help them advance. Splatoon 3 added **checkpoints**: a dropped Rainmaker that is not picked up quickly respawns at the last captured checkpoint, or at center if none was captured — [Game8 Splatoon 3](https://game8.co/games/Splatoon-3/archives/388874)
- Splatoon **overtime** happens when the losing team holds the objective as time ends, or when the winning team's carrier is splatted in the last 15 s. It ends when the leading team regains control, or if the losing team fails to pick up the Rainmaker **within 10 s** — [Inkipedia: Overtime](https://splatoonwiki.org/wiki/Overtime)

### Inferences
- Kaos Arena's **8 s idle return plus instant own-team touch return** is the most defensive-friendly setup in this sample. Reference games use 30 s (Teeworlds, BombSquad, AGMODX, Halo 5 HCS), 60 s (TF2, Halo Infinite BTB), or 10–15 s (UEFN example, H2A HCS). Combined with a short map and 2 s respawns, a dropped flag almost never stays loose long enough to produce the "scramble" moment that Halo and Overwatch explicitly designed for. Candidate tweaks:
  - (a) raise the idle return to about **15–20 s**;
  - (b) replace instant touch-return with a short **stand-on channel (~1.5–2 s, interrupted by damage or enemy presence)**, as in Halo proximity return or Overwatch's 4 s stand;
  - (c) add an Overwatch-style **re-pickup lock (~1–2 s)** after a drop so the killer's team cannot insta-grab and the defenders get a chance.
- **Scoring without your own flag home** (Kaos's current rule) matches TF2 and avoids the classic "both flags taken" standoff. Note that the closest 2D analogue, Teeworlds, does the opposite: it requires your flag home, but pairs that with instant touch-return plus a 30 s idle return, so a standoff is broken quickly by killing the enemy carrier and touching your own flag. It is the right default for casual 3v3 because it keeps scores moving. The flag-home rule (Halo Pro and HCS) suits competitive play but creates standoffs that need extra rules (sudden death, timer pause, return-by-stand).
- **Overtime rule:** first score wins (Halo, Teeworlds, Brawl Ball) is the norm. Halo Infinite's 2022 refinement (overtime only if a flag that could change the result is away; the timer pauses while contested) is a cheap polish that prevents "time expired with a carrier one step from base" anticlimaxes. Overwatch moving flags closer and Brawl Ball removing obstacles are good tools if overtime drags.
- **Carrier penalty:** Kaos uses −10% speed and 1.5× dash recharge, which is mild next to Halo (cannot shoot, slowed) and Overwatch (mobility drops the flag). That fits the "dash should stay fast" feel goal. One cheap, transferable fix is Halo Reach's **anti-exploit**: if carriers can drop or throw the flag, restore full speed only after a short delay.
- **TF2's 10 s team crit boost after a capture** is a snowball accelerant. Do *not* copy it for a casual friends game; if anything, reward the scored-on team.

### Gaps
- Exact Unreal Tournament (UT99/UT2004/UT4) dropped-flag return time: not found in fetched sources.
- Soldat's dropped-flag return timer: not stated in the wiki pages found.
- Current (2025–2026) Halo Infinite Arena CTF flag reset value: only the BTB 40→60 s change and older HCS values were found.
- Overwatch's final CTF ruleset numbers (captures to win, match length after the rework, later Arcade variants): the Overwatch Fandom page returned 402 and PC Gamer's article body was truncated.
- Quake (Threewave/Q3) CTF return timers: not researched within the call budget.
- TF2 respawn-wave values (`mp_respawnwavetime`) and Brawl Stars respawn times: not verified in this session.
- Splatoon Rainmaker carrier penalties (weapon replaced, speed) and the knockout count: the Splatoon wiki returned 403.

---

## 2. Preventing snowballing and stalemates; comeback mechanics; how 3v3 changes CTF dynamics

### Takeaway
Stalemates in CTF come from carriers who cannot be caught (too much mobility), from tiny maps with close bases, and from "both flags taken" standoffs under the flag-home rule. The common fixes are delayed pickup and return timers, mobility restrictions on carriers, sudden-death rules that compress space, and comeback windows such as Splatoon overtime and Gem Grab countdown resets. In 3v3 there is no spare player: Soldat's standard 3v3 shape is two players on the main route and one on an alternate route, with roles that shift as play unfolds.

### Cited Findings
- Overwatch's 2017 CTF failure modes: heroes overpowered as carriers ("could easily run away with the flag"), "stalemates abounded", and stale levels. The fixes were dropping the flag on mobility abilities and adding pickup and return delays so that failed grabs turn into skirmishes over the loose flag — [Kotaku](https://kotaku.com/overwatchs-new-ctf-map-is-a-big-improvement-1822886612)
- Critique of Overwatch CTF maps: tiny maps with close bases let a team hold one point and capture repeatedly, and narrow chokepoints became kill boxes (search snippet) — [Twinfinite](https://twinfinite.net/features/changes-overwatchs-capture-the-flag-mode-needs/)
- Halo Infinite sudden death now pauses the clock while a flag that could change the result is contested, which prevents anticlimactic time-outs — [Player.One](https://www.player.one/halo-infinite-april-5-update-changes-sudden-death-rules-ctf-146701)
- TF2 sudden death only happens if both flags are home. Otherwise overtime continues while an intel is in play — [TF2 Wiki](https://wiki.teamfortress.com/wiki/Capture_the_Flag)
- **Snowball accelerant example:** TF2 gives the capturing team 10 s of crits — [TF2 Wiki](https://wiki.teamfortress.com/wiki/Capture_the_Flag)
- **Comeback examples:**
  - Gem Grab's win countdown resets if the leading team drops below 10 gems, for example when a carrier dies — [Brawl Stars Wiki](https://brawlstars.fandom.com/wiki/Gem_Grab)
  - Splatoon overtime exists specifically for the losing team while they hold the objective, or if the leader's carrier is splatted in the last 15 s — [Inkipedia: Overtime](https://splatoonwiki.org/wiki/Overtime)
  - Halo 3 Attrition CTF uses very long respawns, but **teams respawn when a flag is captured** (search snippet) — [Halopedia CTF](https://www.halopedia.org/Capture_the_Flag)
- Teeworlds resets both flags after every capture, so each point starts from a neutral state and a loose flag cannot carry over — [Teeworlds ctf.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/gamemodes/ctf.cpp)
- **3v3 roles in 2D CTF (Soldat):**
  - Usually two players take the main, bigger route and one takes the alt route, a narrow or isolated path often used to escape with the flag.
  - Playstyle roles are Rusher, Defender ("eliminates leaks") and All-Rounder, agreed before the map and kept flexible. The last player to leave base should defend it.
  - When a teammate has the enemy flag, stay near base.
  - "Preventing a cap is usually better than making one."
  - If your flag is taken and you are near the enemy carrier's escape path, abandon your fight and block that path.

  [Soldat wiki CTF tutorial](https://wiki.soldat.pl/index.php/Soldat's_Comprehensive_Competitive_CTF_Tutorial)
- On the Soldat 3v3 map IceBeam, the layout allows multiple caps in a short time, so players are told to clear the base first. Small maps raise the risk of fast cap chains — [Soldat wiki CTF tutorial](https://wiki.soldat.pl/index.php/Soldat's_Comprehensive_Competitive_CTF_Tutorial)
- Unreal mapping guidance recommends leaning toward favoring attackers so that defense has to concentrate on the base — [Unreal Wiki: Mapping for CTF](https://unrealarchive.org/wikis/unreal-wiki/Legacy:Mapping_For_CTF.html)

### Inferences
- **The main stalemate and snowball risks for Kaos Arena:**
  - Short map plus 2 s respawn at the base means defenders come back almost instantly, so attacks can stall (turtling).
  - Free scoring while your own flag is away, plus an 8 s return, can produce rapid trade-caps (ping-pong) instead of standoffs. Ping-pong is fine for casual play, but it can feel random.
  - The dash is the main mobility tool. If carriers out-dash pursuers, captures snowball. The 1.5× dash recharge penalty is the lever to tune.
- **Cheap, transferable anti-snowball levers:**
  - Reset both flags after each capture (Teeworlds does this; check whether Kaos already does).
  - Give a short "kickoff" pause or a shared respawn after each capture, in the spirit of Halo Attrition, so 3v3 does not degenerate into one player farming a team that is still respawning.
  - Never reward the scorer with combat buffs.
  - Optionally shorten the scored-on team's next respawn (inference, unsourced).
- **3v3 specifics:**
  - With 3 players the natural split is 1 defender / 1 attacker / 1 flex, or Soldat's 2-main / 1-alt.
  - Every death opens a 2 s numbers advantage (33% of the team), which is large. Respawn time is therefore the most sensitive balance knob in 3v3. Soldat's competitive 3v3 uses 3–5 s.
  - A 2 s respawn is very forgiving, which suits casual friends play, but it makes defense strong because the base is also the spawn point.
  - Inference: consider a ~3 s respawn, or keep 2 s but move spawns slightly behind or around the flag room (Unreal guidance below).

### Gaps
- No published data was found on 3v3-specific CTF win rates or capture frequency.
- No designer postmortem was found specifically on CTF in mobile or phone small-team games. Brawl Stars has no CTF mode, and its official design blogs were not reachable.
- The respawn-wave (TF2) versus individual respawn trade-off for 3v3 was not sourced in this session.

---

## 3. Map design principles: symmetry, routes, chokepoints, sightlines, spawn-to-flag distance, flag rooms, verticality, flow (CTF and 2D platform arenas)

### Takeaway
Use mirror symmetry, two or three interconnected routes (braids or figure-eights) that cross over, and flag rooms with more than one entrance, room for both teams and an obvious flag landmark. Put spawns *around* the flag room, never inside it and never far forward. In 2D, vertical stacking matters most: Unreal warns that stacked bases let upper players drop onto lower ones, and Soldat notes that high and low routes trade speed for safety. Very small maps with close bases cause repeat-cap chains and kill boxes.

### Cited Findings
- **Flow and chokepoints:** in CTF, flow matters only between the two flag bases. Flag rooms are dead ends, so CTF maps need natural chokepoints, unlike deathmatch maps — [Unreal Wiki: Mapping for CTF](https://unrealarchive.org/wikis/unreal-wiki/Legacy:Mapping_For_CTF.html)
- **Flag-room styles:** large and open, or small with obstacles. Neither inherently favors attack or defense. Put the flag on an obvious feature or in the room center without blocking movement. Ownership must be obvious ("there should be no question in a player's mind"). Give defenders health and ammo, but place strong weapons away from the flag — [Unreal Wiki](https://unrealarchive.org/wikis/unreal-wiki/Legacy:Mapping_For_CTF.html)
- **TF2 flag-room checklist:** space for both attackers and defenders, **more than one entrance**, a few good defensive (sentry) positions, and cover. Flags and capture zones should use landmarks so players find them quickly (search snippet; the page returned 403) — [Valve Developer Wiki: Flag Based Goal Systems](https://developer.valvesoftware.com/wiki/TF2/Flag_Based_Goal_Systems)
- **Spawn placement:**
  - Spawns near the map center favor defense; spawns behind or level with the flag favor attackers escaping.
  - Place spawns **around the flag room, not inside it**, and no closer to center than about halfway through the base.
  - Lean toward favoring attackers.

  [Unreal Wiki](https://unrealarchive.org/wikis/unreal-wiki/Legacy:Mapping_For_CTF.html)
- **Pacing archetypes:**
  - Slow: a long, open center with one chokepoint.
  - Medium: corridors with multiple routes and one chokepoint per base just past the first door.
  - Fast: "always small", a figure-eight or straight line with occasional obstacles.
  - Preferred route models are **figure-eights or braids with crossover points and loops**.

  [Unreal Wiki](https://unrealarchive.org/wikis/unreal-wiki/Legacy:Mapping_For_CTF.html)
- **Orientation aids:** color routes at each end to match their base, keep the center neutral, and add wall markers pointing to the flag rooms — [Unreal Wiki](https://unrealarchive.org/wikis/unreal-wiki/Legacy:Mapping_For_CTF.html)
- **Symmetry:** recommended for guaranteed balance, either mirrored or rotational. Asymmetric layouts need extensive playtesting. A symmetric layout can still use asymmetric theming. **Stacked bases are risky** because upper-team players can drop into the lower base and overwhelm it. Give each base equal pickups — [Unreal Wiki](https://unrealarchive.org/wikis/unreal-wiki/Legacy:Mapping_For_CTF.html). Valve's TF2 design theory also says symmetric layouts simplify balance (search snippet) — [Valve Developer Wiki: TF2 Design Theory](https://developer.valvesoftware.com/wiki/Team_Fortress_2_level_design/Design_Theory)
- **Multiple interconnected lanes with chokepoints** create route trade-offs (UT Blitz analysis, search snippet) — [80.lv](https://80.lv/articles/unreal-tournament-blitz-level-design)
- **2D CTF maps (Soldat 3v3):**
  - Popular 3v3 maps (Guardian, Rotten, IceBeam, Wretch, Blade) are small and fast-paced.
  - Rotten has upper and lower routes, and **the low route is faster**, so cover it when a teammate is escaping.
  - Guardian has low and mid routes plus a middle bridge, and a central position surrounded by walls is easy to defend.
  - **Positioning: on small, closed maps, being below an opponent is often an advantage; on open maps, being above is better.**

  [Soldat wiki CTF tutorial](https://wiki.soldat.pl/index.php/Soldat's_Comprehensive_Competitive_CTF_Tutorial)
- **2D engine detail (Teeworlds):** touching or grabbing a flag requires line of sight, so you cannot grab through terrain. A dropped flag falls under gravity, bounces (factor 0.5), and resets if it lands on a death tile — [Teeworlds ctf.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/gamemodes/ctf.cpp); [Teeworlds flag.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/entities/flag.cpp)
- **Flag-stuck failure mode:** a flag can drop into unreachable pits. The Unreal fix is a return zone at the bottom of every drop — [Unreal Wiki](https://unrealarchive.org/wikis/unreal-wiki/Legacy:Mapping_For_CTF.html)
- **Overwatch's improved CTF map (Ayutthaya):** two bases face each other across a small courtyard, with multilayered bases and cover that keep both teams in close contact and allow varied strategies. Overwatch's earlier small maps with close bases enabled repeat caps — [Kotaku](https://kotaku.com/overwatchs-new-ctf-map-is-a-big-improvement-1822886612); [Twinfinite](https://twinfinite.net/features/changes-overwatchs-capture-the-flag-mode-needs/)
- **Platform-fighter stage convention:** a large central platform plus smaller platforms above it. Smash's "Battlefield" layout (a base with three platforms in a pyramid) is cited as simple but strategically varied. Layout changes which fighters are favored; a lone flat platform favors strong ground fighters — [Wikipedia: Platform fighter](https://en.wikipedia.com/wiki/Platform_fighter); [StrategyWiki: Smash 3DS stages](https://strategywiki.org/wiki/Super_Smash_Bros._for_Nintendo_3DS/Stages)
- **Readability:** the more complicated a room's layout, the harder it is for players to parse (platformer context, search snippet) — [Game Design Skills: 2D game levels](https://gamedesignskills.com/game-design/2d-game-levels/)

### Inferences (applied to a 2D side-view, ~3–4 screens wide, 3v3 map)
- **Routes:** a side-view map naturally gives **high, mid and low lanes**. Following Soldat, make one lane fast but exposed (low/ground: shortest path, more cover from enemies above), one slower but safer or ambush-friendly (high), and a mid lane that crosses both. Add **crossover points** (drop-throughs on one-way platforms, jump pads) so the lanes form a braid rather than three isolated corridors. With 3 players this matches the 2-main / 1-alt pattern.
- **Flag room:** at least **two entrances on different heights** (for example a ground door and a roof drop), a clear landmark (colored banner, stand glow), some cover for defenders but not a sealed box, and no strong pickups right at the flag.
- **Spawn placement:** if spawns sit *on* the flag, a 2 s respawn makes defense dominant. Move spawns slightly *behind* the flag (toward the wall) or *around* it on a different level, so respawning defenders must travel 1–2 s to reach the flag. That gives attackers a real window.
- **Map length:** with a 3–4 screen map and a camera that shows about one screen, base-to-base travel probably takes several seconds. Inference only: aim for about 6–10 s base-to-base for an unhindered carrier. Overwatch shows maps that are too small cause repeat caps, while Halo and UT "slow" maps suit bigger teams. Playtest and measure (see section 5).
- **Vertical stacking warning:** avoid placing a base directly *under* a contested high route where attackers can drop straight onto the flag (Unreal's stacked-base warning).
- **Closed sides and bottom** remove the "flag in a pit" problem. Still make sure a dropped flag cannot land in a spot that is hard to reach, such as under a one-way platform only reachable from below, or behind a jump-pad-only ledge.
- **Mirror symmetry** fits a 3v3 casual game well. Add asymmetric *theming* (base colors, props) so players always know which half they are in, color-code lanes per base, and give the center a neutral color, as Unreal recommends.

### Gaps
- Valve's TF2 Design Theory and Flag Based Goal Systems pages returned 403, so their concrete numbers (walk timings, spawn-to-point times) could not be extracted.
- No Teeworlds map-design guide or official ctf1–ctf7 layout analysis was found within the call budget.
- No TowerFall, Brawlhalla or other 2D-arena postmortem with numeric guidance was found.
- No source gave numeric base-to-base travel times or map-size-per-player rules for CTF.

---

## 4. UI and feedback for objectives (off-screen indicators, flag-status HUD, announcer callouts, kill feed, minimap) when the camera follows only one player

### Takeaway
Shipped CTF games always surface flag state outside the player's own view: TF2 carriers glow through walls, Teeworlds broadcasts grab, drop, return and capture events and sends the drop time to clients, and competitive Soldat players type callouts like "EFC LOW". When the camera follows one character, the essentials are an edge-pinned off-screen arrow for both flags and carriers, a persistent flag-status HUD (home / taken / dropped plus return countdown), and short event callouts. A minimap and a kill feed are secondary.

### Cited Findings
- TF2 makes flag carriers **visible through walls with a health-based glow** — [TF2 Wiki](https://wiki.teamfortress.com/wiki/Capture_the_Flag)
- Teeworlds sends dedicated CTF event messages to clients (`GAMEMSG_CTF_GRAB`, `GAMEMSG_CTF_DROP`, `GAMEMSG_CTF_RETURN`, and capture). The flag's drop tick goes into the client snapshot so clients can show return timing — [Teeworlds ctf.cpp](https://raw.githubusercontent.com/teeworlds/teeworlds/master/src/game/server/gamemodes/ctf.cpp)
- In competitive 2D Soldat, players rely on taunts and callouts such as "EFC LOW" and "FFC LOW" (enemy or friendly flag carrier low on health) to share flag positions, which shows the information is critical. When a flag leaves its spot, "the game is at a critical point" — [Soldat wiki CTF tutorial](https://wiki.soldat.pl/index.php/Soldat's_Comprehensive_Competitive_CTF_Tutorial)
- Halo Infinite Ranked CTF **disables the motion tracker**, so its competitive CTF works without a radar or minimap. That is a 3D game with a free camera — [Halopedia: Capture the Flag](https://www.halopedia.org/Capture_the_Flag)
- **Off-screen indicator pattern:** show a full icon on the target when it is on screen, and switch to an arrow pinned to the screen edge when it is off screen. Epic's UDK documentation describes clamping indicators to the screen edges and pointing toward the target, with special handling when the target is behind the camera. The behind-camera case does not apply in 2D — [Epic UDN: Adding On-Screen Indicators](https://udn.epicgames.com/Three/DevelopmentKitGemsAddingOnScreenIndicators.html)
- A common indie failure is indicators that vanish or jump to the wrong side (devlog) — [Well Played Studios devlog](https://well-played-studios.itch.io/same-day-delivery/devlog/955758/the-struggle-of-the-directional-marker)
- Clamping an indicator's position to the camera bounds once the target leaves view is the standard approach (Godot forum, search snippet) — [Godot forum](https://forum.godotengine.org/t/putting-an-indicator-on-the-edge-of-the-screen-for-an-off-screen-target/29020)
- A patent on off-screen indicators for **mobile** multiplayer games notes that small displays reduce UI space. It suggests indicators carry context, such as an enemy close just off-screen (MOBA example) — [Justia patent 20220347573](https://patents.justia.com/patent/20220347573)
- Halo has a dedicated "Flag Returned" announcer callout; Halopedia has a page for it (title only, not fetched) — [Halopedia: Flag Returned](https://halopedia.org/Flag_Returned)
- Splatoon 3 shows the objective's progress and checkpoints, and Rainmaker requires all players to track one objective across the map (general description) — [Nintendo: Beginner Basics for Splatoon 3](https://splatoon.nintendo.com/en/news/beginner-basics-for-splatoon-3-the-ins-and-outs-of-playing-online)

### Inferences (priority order for Kaos Arena, camera on own character only)
1. **Edge-pinned off-screen arrows** (must-have):
   - your own flag when it is not home, or the enemy carrier holding it, in red/urgent style;
   - the enemy flag or its stand;
   - your team's carrier when one of your teammates holds the flag.

   In 2D this is a simple clamp of the target's direction vector to the screen rectangle, with no behind-camera case. Add a distance cue (arrow size or opacity) and a pulse when the target is a carrier.
2. **Persistent flag-status HUD** (must-have): two small flag icons near the score with states HOME / TAKEN (carrier portrait) / DROPPED with a **return countdown ring**. The 8 s return makes the countdown more important, not less.
3. **Event callouts and announcer** (must-have for a phone game played among friends in the same room): short center-screen banners plus voice or sound for "Bayrağımız alındı!", "Bayrak düştü", "Bayrak geri döndü", "SAYI!", "Uzatma". Keep these distinct from combat SFX.
4. **Carrier highlight:** a glow or outline on carriers, like TF2's through-walls glow, plus a trail, so a carrier passing through the frame is instantly readable.
5. **Mini-strip map** (optional, nice-to-have): for a 3–4-screen horizontal map, a thin 1D bar at the top edge showing teammate, enemy-carrier and flag positions is cheaper and more readable on phones than a full minimap. It is an inference that this fits side-view well.
6. **Kill feed:** low priority. In 3v3, a small "X down — respawn 2 s" indicator on teammate portraits is more useful than a scrolling feed.

### Gaps
- No primary design writeup was found on announcer callout design for CTF, or on carrier HUDs in Halo, UT or TF2.
- No source compared minimap versus edge indicators in 2D side-view games.
- No data was found on readability of off-screen indicators on small phone screens beyond the patent's general statement.

---

## 5. Match pacing: match length for casual sessions, time to first capture, number of captures

### Takeaway
"First to 3 captures" is the near-universal default (Halo, TF2), with time limits from 2–3 min rounds (Halo one-flag) to 7 min (Overwatch CTF 2017) and 10 min (Soldat 3v3 competitive, cap limit 10). Small-team mobile objective modes resolve in just a few goals (Brawl Ball: first to 2). For a phone game among friends, short matches with a clear goal and a decisive overtime are the reference pattern. Kaos Arena's 120 s in code is very short; the design doc's 5 min + 1 min overtime sits mid-range.

### Cited Findings
- Halo default: **3 captures** to win. Infinite Ranked also has a 5-capture variant — [Halopedia: Capture the Flag](https://www.halopedia.org/Capture_the_Flag)
- Halo round-based one-flag: **2-minute** offense/defense swaps (CE Assault, 5 to win). Halo 2 One Flag uses **3-minute rounds** (Fast: **2-minute**), first to 3 — [Halopedia: Capture the Flag](https://www.halopedia.org/Capture_the_Flag)
- TF2: default capture limit **3** — [TF2 Wiki](https://wiki.teamfortress.com/wiki/Capture_the_Flag)
- Overwatch CTF 2017: **7 min** matches with no additional rounds when the timer hits zero, criticized as too short given stalemates (search snippet) — [Twinfinite](https://twinfinite.net/features/changes-overwatchs-capture-the-flag-mode-needs/)
- Soldat competitive 3v3: **10 min** per map, **capture limit 10**, 3–5 s respawn, best of 3 maps — [Soldat wiki CTF tutorial](https://wiki.soldat.pl/index.php/Soldat's_Comprehensive_Competitive_CTF_Tutorial)
- Brawl Ball (3v3 mobile): **first to 2 goals**, overtime if tied — [Gamewith](https://gamewith.net/brawlstars/article/show/2128)
- Gem Grab (3v3 mobile): a win needs **10 gems held for 15 s** — [Pocket Gamer](https://www.pocketgamer.com/brawl-stars/brawl-stars-cheats-and-tips-everything-you-need-to-know-about-gem-grab-mode)

### Inferences
- **Recommendation band for Kaos Arena:** first to **3** captures with a **4–5 min** cap and a **sudden-death overtime of ~60 s** (first capture wins). This matches the design doc and the Halo/TF2 "3 caps" norm. If overtime ends with no capture, use a tiebreak that is simple and does not feel random: a draw, flags moved toward center as in Overwatch, or the team whose flag is home wins.
- **The 120 s code value** gives at most about 40 s per capture at a 3-cap pace. On a 3–4-screen map with 2 s respawns, most 120 s matches would probably end on time with 0–1 captures. That is an inference to validate with playtest telemetry: log time-to-first-capture, captures per match, and the share of matches decided in overtime.
- **Suggested playtest targets** (inference, not sourced): first capture at about 60–90 s; about 2–4 total captures per match; fewer than 30% of matches reaching overtime. If the first capture comes later than about 120 s, the map is too defensive (shorten it, move spawns back, lengthen the return timer). If 3 caps routinely happen in under 2 min, the map is too open or the carrier is too fast (Overwatch and IceBeam repeat-cap problem).
- Mobile references (Brawl Ball first to 2, Gem Grab's 15 s hold) suggest friends on phones tolerate short, decisive matches. Keep "time to rematch" low.

### Gaps
- No published data was found on average time-to-first-capture or captures per match for any CTF game.
- No source was found for typical Brawl Stars match duration (the 2–3 min often cited from memory was not verified) or for casual-session length on mobile.
- No research was found on optimal match length for local, same-room friend groups playing on phones.
