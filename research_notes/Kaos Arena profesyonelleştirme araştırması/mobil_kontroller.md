# Mobile touch controls for a real-time 2D brawler in the phone browser (patterns, aim assist, iOS Safari / Android Chrome constraints) — research notes, Nov 2026

Scope reminder: Kaos Arena = 2D side-view platform team brawler, landscape, phone browser, Godot 4 web export (single-threaded). Planned layout: left virtual stick (move + aim/dash direction) and 4 right-side buttons (Jump, Dash, Attack, Special). Hard limit of 4 buttons. Research date: 2026-11-21.

---

## 1. How reference games handle movement, aiming, skill aiming and jump on touch

### Takeaway
The proven pattern is a left-side movement stick plus right-side action controls. The best-known way to make aiming on touch both easy and deep is the Brawl Stars / MOBA "dual-mode button": **tap = auto-aimed quick action, press-and-drag = manual aim with a preview, release = fire**. Platform fighters such as Brawlhalla offer fully customisable touch layouts, but reviewers say touch players are at a clear disadvantage against controller players. Precise directional fighting is the hardest thing to do on glass.

### Cited Findings
**Brawl Stars (Supercell)**
- The left side is a virtual movement joystick. The right-side attack control can be dragged to aim and released to fire, or tapped for an auto-aimed quick shot. Control positions can be adjusted in settings. — [Brawl Stars Fandom wiki (via search)](https://brawlstars.fandom.com/wiki/Mega_Box)
- Tapping the attack joystick makes the brawler fire at the nearest damageable target. The Super button works the same way: tap to auto-fire, drag to aim. — [Pocket Tactics](https://www.pockettactics.com/brawl-stars/download)
- Settings offer "Tap to move" versus "Joystick Move". In joystick mode, tapping attacks. — [PocketGamer beginner guide](https://www.pocketgamer.com/articles/074501/brawl-stars-tips-and-tricks-a-guide-for-the-beginner-brawler/)
- Design history: the game started in landscape with tap-to-move. The team later settled on drag-to-aim, which led to portrait mode. The beta shipped with two control options, one of which was drag-to-shoot with tap-to-move. This shows Supercell iterated heavily on controls. — [Deconstructor of Fun, 2018](https://deconstructoroffun.com/blog/2018/5/11/bs)
- Player/guide consensus: auto-aim (tap) suits close range. Manual aim (drag) is needed for long range, predictive shots and skill-shot Supers. These are secondary SEO guides, so treat them as opinion. — [Lootbar guide](https://www.lootbar.com/blog/en/best-brawl-stars-control-settings-and-layout-guide.html), [MEmu guide](https://www.memuplay.com/blog/?p=51917)

**Wild Rift / MOBAs (Riot, Moonton)**
- In Wild Rift, a skillshot is cast by pressing the ability and dragging the thumb outward, which creates a second virtual joystick for aiming. Players can pick a Default or an Alternative cancel method. With the Alternative method, targeting outside the ability's range cancels it. — [Dot Esports / Yahoo controls guide](https://sg.news.yahoo.com/how-to-wild-rift-controls-button-layout-settings-pro-134837982.html), [Boostroom beginner guide](https://boostroom.com/blog/lol-wild-rift-beginner-guide-settings-roles-and-first-ranked-tips)
- A guide notes that a low button deadzone causes minor finger movement to be read as aiming during a tap cast. This is the classic tap-vs-drag misfire. — [Wild Rift settings guide (search summary)](https://dotesports.com/?p=334550)
- Riot redesigned a champion mechanic for mobile (Irelia's Bladesurge reset) because aiming takes more steps on touch than on PC. Mechanics get adapted to touch, not only the controls. — [Wild Rift Dev: Irelia](https://wildrift.leagueoflegends.com/en-sg/news/dev/dev-irelia-dances-her-way-to-wild-rift/) (from search summary; page not fetched)
- Mobile Legends offers auto-target priority settings: Lowest HP ratio, Lowest HP, and Closest target. Guides recommend Closest for melee and Lowest HP for assassins/marksmen. There is also a "Hero Lock" mode, where tapping/dragging the basic attack onto a target locks onto it. — [ONE Esports settings](https://www.oneesports.gg/mobile-legends/best-settings-mobile-legends/), [ONE Esports Hero Lock](https://www.oneesports.gg/mobile-legends/how-to-turn-on-hero-lock-mode/), [Gamers Decide](https://gamersdecide.com/articles/mobile-legends-best-control-settings) (community guides, not official)

**Platform fighters / action platformers**
- Brawlhalla mobile (Ubisoft) offers extensive virtual control customisation and controller support. — [Ubisoft News](https://news.ubisoft.com/en-us/article/1kyM6xMlvLXtYa0un5XpKN/brawlhalla-now-available-on-mobile)
- Reviewers: "anyone using touch controls is at a distinct disadvantage when facing off against peers using a controller", and touch play takes "a lot of getting used to". — [PocketGamer review](https://ee.pocketgamer.com/articles/084083/brawlhalla-review-a-mobile-port-done-right/), [148Apps review](https://www.148apps.com/reviews/brawlhalla-review)
- Dead Cells mobile: the left-side stick floats by default and can optionally be fixed. Buttons can be repositioned and resized. Swipe to dodge. There is an optional "Auto-Hit" mode that automatically hits enemies within range of the primary weapon. — [Dead Cells App Store listing](https://apps.apple.com/gb/app/id1389752090), [NME review](https://www.nme.com/reviews/dead-cells-review-a-good-mobile-port-of-an-excellent-roguelike-game-2699135), [Android Central](https://androidcentral.com/dead-cells-android-game-week)
- A 2D fighter review argues that the game "demands precision, and that's not something a touchscreen joystick can provide". Street Fighter x Tekken Mobile maps attacks/specials to dedicated touch buttons. Clan N skips the stick entirely and uses one-thumb move-and-attack. — [search summary of PocketGamer / Gamezebo reviews](https://www.gamezebo.com/reviews/street-fighter-x-tekken-mobile-review/)

### Inferences
- For Kaos Arena, the Brawl Stars model maps cleanly onto the 4-button limit with no extra buttons. **Attack and Special keep the existing behaviour on tap** (stick direction, or facing direction if the stick is idle, plus light aim assist). **Press-and-drag on the Attack/Special button** becomes an optional manual-aim override with a direction preview and release-to-fire. This adds "aim independently of movement" without a fifth button. It deviates from the planned "direction always from left stick", so make it an option (e.g. on for Special only).
- Brawlhalla-style "direction + button = different move" (Smash-like side/up/down attacks) is the most precision-hungry pattern on touch, and reviewers call it the weakest. If Kaos Arena uses stick direction to choose attack variants, keep the angle sectors wide (see section 4) and make the default attack forgiving.
- Patterns that would exceed 4 buttons: MOBA layouts (attack plus 3 skills plus spells/items/recall), Brawl Stars' extra gadget/hypercharge buttons, and Dead Cells' many weapon/skill buttons. The details of those layouts are from general knowledge and were not verified here. Avoid copying them. Fold variants into gestures on existing buttons instead.
- An "Auto-Hit"-style assist (Dead Cells) is acceptable in PvE but would be unfair in PvP. Restrict it to tutorial/bots if it is ever used.

### Gaps
- No primary-source description of Brawlhalla mobile's default touch mapping, i.e. how attack direction is chosen (stick vs. swipe). The search only confirmed that it is customisable.
- Found nothing usable on Stick Fight mobile, Roof Rage mobile, Grimvalor, or Call of Duty Mobile touch/aim-assist specifics. Searches returned nothing on Grimvalor, and CoD Mobile was not reached within the tool-call budget.
- No Supercell developer interview with numeric values (auto-aim range, drag threshold).

---

## 2. Joystick type, dead zones, button size and placement, customisation, opacity, haptics

### Takeaway
Apple's own HIG (updated June 2025) recommends a **floating thumbstick that appears wherever the thumb lands** on the left side. It also recommends buttons of **at least 44×44 pt** for frequent controls (28×28 pt for minor ones), placed away from the Home indicator and Dynamic Island, with clear visual press states and haptics. Android recommends **48×48 dp (~9 mm) with ≥8 dp spacing**. Use a small (~10–15 % of radius) **scaled radial** dead zone, and make layout and size customisable.

### Cited Findings
**Apple HIG — Game controls (change log: updated June 9, 2025)**
- "Make sure frequently used controls are a minimum size of 44x44 pt, and less important controls, such as menus, are a minimum size of 28x28 pt." — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls)
- Placement: take into account device boundaries and safe areas. Make sure buttons "don't overlap system features like the Home indicator or Dynamic Island on iPhone". Place frequently used buttons near the player's thumb, "avoiding the circular regions where players expect movement and camera input to happen". Put secondary controls such as menus at the top of the screen. — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls)
- Movement: "opt to show a virtual thumbstick wherever the player lands their thumb instead of a static thumbstick position". Players expect movement on the left side of the screen. Use "as large of an input area as possible". — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls)
- Feedback: "Always include visible and tactile press states". Add a visual press effect such as a glow "that they can see even when their finger is covering the control", combined with sound and haptics. — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls)
- Iconography: use symbols that depict the action (e.g. a weapon for attack) and avoid "A, X, R1". — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls)
- Visibility: hide controls when an action isn't available. Consider hiding the movement control until the player touches the screen. Apple's illustration shows the stick more visible while moving and less visible at rest. — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls)
- The "Designing for games" table gives iOS/iPadOS a default button size of 44×44 pt and a minimum of 28×28 pt, and a minimum text size of 11 pt (17 pt default). It names aspect ratios to support: 16:10, 19.5:9, 4:3. It recommends letting players customise "game control mapping". — [Apple HIG: Designing for games](https://developer.apple.com/design/human-interface-guidelines/designing-for-games)
- Apple's Gestures guidance says to enlarge tap targets rather than the visible control, so a touch can register slightly outside the visual bounds. — [Apple HIG: Gestures (search summary)](https://developer.apple.com/design/human-interface-guidelines/gestures)

**Android / Google**
- Touch targets should be at least 48×48 dp, separated by 8 dp or more. 48 dp is about 9 mm physically, regardless of screen. Padding can bring a smaller icon up to a 48 dp target. — [Google Accessibility Help: Touch target size](https://support.google.com/accessibility/android/answer/7101858), [Android developers: accessible apps](https://developer.android.com/guide/topics/ui/accessibility/apps)
- WCAG 2.1 AAA uses 44×44 CSS px. WCAG 2.2 AA minimum is 24 px. — [web.dev: Accessible tap targets](https://web.dev/articles/accessible-tap-targets), [Deque](https://docs.deque.com/devtools-mobile/2025.7.2/en/android-touch-target-spacing)

**Floating vs fixed, dead zones**
- Fixed: the base stays in one predictable spot. Floating: the base appears where the thumb lands, which is more ergonomic and less cluttered. Define a joystick spawn region (often the left half) to avoid conflicts with UI. — [Cursa: Touch controls for mobile games](https://cursa.app/en/page/touch-controls-for-mobile-games-input-patterns-and-feedback) (secondary tutorial)
- A suggested dead zone of 10–15 % of base radius "works for most games". — [Cursa](https://cursa.app/en/page/touch-controls-for-mobile-games-input-patterns-and-feedback). The Godot asset "Virtual Joystick DX" (compatible with 4.6+, tested on 4.7) defaults to a 0.15 dead-zone fraction and offers an "Active Region" for dual-stick setups. — [Godot Asset Store: Virtual Joystick DX](https://store.godotengine.org/asset/repechul/virtual-joystick-dx/)
- Do not simply zero input below the threshold ("clipping … all the precision that exists inside the dead zone is completely lost"). Use a **scaled radial dead zone** that rescales the remaining range to 0..1. — [Game Developer: Doing thumbstick dead zones right](https://www.gamedeveloper.com/disciplines/doing-thumbstick-dead-zones-right)
- Clamp displacement to the base radius and normalise output to −1..1. — [Cursa](https://cursa.app/en/page/touch-controls-for-mobile-games-input-patterns-and-feedback)
- Dead Cells ships a floating stick by default with a "fixed" option. — [NME review](https://www.nme.com/reviews/dead-cells-review-a-good-mobile-port-of-an-excellent-roguelike-game-2699135)
- A Wild Rift coach recommends turning off "locked button centers" (i.e. letting the skill-aim stick centre where the finger lands) for easier skill-shot aiming. — [Yahoo/Dot Esports Wild Rift controls](https://sg.news.yahoo.com/how-to-wild-rift-controls-button-layout-settings-pro-134837982.html)

**Godot built-in VirtualJoystick (in "latest"/4.7 dev docs, not confirmed in stable 4.6)**
- Modes: Fixed (0), Dynamic (1: base jumps to the initial touch, returns on release), Following (2: base follows the finger if it leaves range). Properties: `deadzone_ratio` (default 0.0), `clampzone_ratio` (1.0), `visibility_mode` Always / When-touched, `joystick_size` 100 px, `tip_size` 50 px. It maps to `action_up/down/left/right`. Signals: `tapped()` (released without moving), `flicked(input_vector)` (left the dead zone, then released), `flick_canceled()` (re-entered the dead zone). — [Godot docs (latest): VirtualJoystick](https://docs.godotengine.org/en/latest/classes/class_virtualjoystick.html)

**Haptics**
- Apple recommends haptics with press states (native Core Haptics). — [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/game-controls)
- In the browser, the Vibration API is **not supported on iOS**. — [firt.dev iOS PWA compatibility (updated 13 Oct 2026)](https://firt.dev/notes/pwa-ios/)
- Safari 18 added haptic feedback for `<input type=checkbox switch>` on iOS. A widely used hack programmatically clicks a hidden switch label to trigger a haptic tick (`ios-haptics` library). The library README claims it only works on iOS 17.4–26.4 because Apple patched it in 26.5. This is unconfirmed by Apple. A WebKit bug asks for the haptic to require user activation. — [Safari 18 release notes](https://developer.apple.com/documentation/safari-release-notes/safari-18-release-notes), [ios-haptics README](https://unpkg.com/ios-haptics@3.1.1/README.md), [WebKit bug 285120](https://bugs.webkit.org/show_bug.cgi?id=285120)
- On Android Chrome, `navigator.vibrate()` works and libraries use it first. — [ios-haptics README](https://unpkg.com/ios-haptics@3.1.1/README.md)

### Inferences
- **Units:** In Safari/Chrome, 1 CSS px ≈ 1 pt/dp (device-independent pixel). A 44 pt minimum is therefore about 44 CSS px, which is about 132 physical px on a 3× iPhone. The Godot canvas may render in physical pixels (HiDPI), so control sizes must be computed from the page's devicePixelRatio / screen scale, not raw viewport pixels. The exact Godot web API for this was not verified here.
- Suggested starting values (to tune in playtests, not from a source): left stick base radius ≈ 60–70 CSS px (≈ 120–140 px diameter), knob ≈ 45 % of base, dead zone 12 % (scaled radial), clamp at 100 % of radius. Floating/Dynamic stick spawning anywhere in the left ~40–45 % of the screen below the top HUD band. Main buttons (Attack, Jump) ≈ 64–80 CSS px. Secondary buttons (Dash, Special) ≥ 56 CSS px. Gaps ≥ 8–12 px. Hit areas 15–25 % larger than the visible art. All are well above Apple's 44 pt and Android's 48 dp minimums, because fast action games mis-hit more than menus do.
- A right-thumb "arc" layout puts the most-used button (Attack) at the thumb's resting spot, with Jump, Dash and Special in an arc around it. This follows Apple's "near the thumb" guidance and its landscape heat map (image not readable in text).
- Opacity: semi-transparent at rest (e.g. 35–50 %), full opacity with glow on press. The stick fades when idle, per Apple's "visible while moving, less visible at rest" illustration. Exact opacity values are not from a source.
- Provide a layout editor (position, size, opacity) plus "floating vs fixed stick". Apple, Dead Cells, Brawlhalla and Brawl Stars all let players customise.
- Haptics on iPhone web are effectively unavailable or unreliable as of late 2026. Rely on visual and audio press feedback, and use `navigator.vibrate(10–20 ms)` only on Android. The duration is an inference.

### Gaps
- No primary source with numeric dead-zone, stick-radius or opacity values from shipped AAA mobile games (Supercell, Riot). The figures above come from tutorials/assets or are inferences.
- Could not read Apple's landscape heat-map image, so only the text guidance is captured.

---

## 3. Aim assist: target selection, snap/magnetism, auto-aim on tap, PvP fairness

### Takeaway
There are three building blocks. (1) A **targeting cone/radius** selects candidates. (2) A **priority rule** picks one (nearest, lowest HP, or closest to the aim direction). (3) Either **bullet magnetism** (bend the shot toward the target at fire time) or **friction/magnetism** (slow or pull the reticle; less relevant for a stick-direction 2D game). Mobile games expose tap-to-auto-aim plus drag-to-manual. Good aim assist is subtle, range-limited, and weaker than a skilled manual aim.

### Cited Findings
- Halo's "magnetism" slows the player's turning speed while an enemy is within a certain radius of the reticle. "Friction" similarly reduces turn speed when a target is in sight. The radius varies by weapon, shrinks when zoomed, fades with distance, and stops beyond a per-weapon limit. Some games use an outer, weaker radius that ramps toward the inner one. — [Halopedia: Magnetism](https://halopedia.org/Magnetism), [Halopedia: Friction](https://www.halopedia.org/Friction), [Halopedia: Aim assist](https://www.halopedia.org/Aim_assist)
- "Bullet magnetism" slightly changes the direction of shots when they're fired so they go toward the enemy even when the reticle isn't exactly on target. — [Halopedia: Aim assist](https://www.halopedia.org/Aim_assist)
- Aim-assist systems "are typically designed to be subtle and difficult to notice". — [Halopedia: Aim assist](https://www.halopedia.org/Aim_assist)
- Destiny models aim assist as an invisible cone projected from the player up to a certain distance. A higher Aim Assistance stat widens the cone angle. — [Destiny wiki: Aim Assistance](https://d2.destinygamewiki.com/wiki/Aim_Assistance)
- Minecraft Bedrock's official aim-assist camera preset exposes a horizontal targeting-cone angle configurable from **10 to 90 degrees**. — [Microsoft Learn: Intro to aim assist (Minecraft)](https://learn.microsoft.com/en-us/minecraft/creator/documents/camerasystem/introtoaimassist)
- Brawl Stars: tap = fire at the nearest damageable target. Drag = manual aim. — [Pocket Tactics](https://www.pockettactics.com/brawl-stars/download)
- Mobile Legends exposes the priority rule as a player setting (Lowest HP ratio / Lowest HP / Closest), plus a manual "lock" by dragging onto a target. Some guides call its auto-aim poor and recommend turning it off. Opinions conflict. — [ONE Esports](https://www.oneesports.gg/mobile-legends/best-settings-mobile-legends/), [Gamers Decide](https://gamersdecide.com/articles/mobile-legends-best-control-settings)
- Primary tuning references cited by Halopedia (not checked here): GDC "Techniques for Building Aim Assist in Console Shooters" (2013), "BF4 Aim Assist Explained" (2014). — [Halopedia: Aim assist](https://www.halopedia.org/Aim_assist)

### Inferences
- For a 2D side-view brawler with stick-direction attacks, "friction"/reticle slowdown does not apply, because there is no free-moving reticle. The relevant tool is **direction snapping (bullet magnetism)** at the moment of attack. Proposed algorithm (inference, to be tuned):
  1. Input direction d = stick vector if |stick| > dead zone, else facing direction (±X).
  2. Candidates = living enemies within the attack's max range × ~1.1 and within a cone of ±θ around d. Start θ ≈ 20–25° for stick-aimed attacks and ≈ 35–45° for idle/facing attacks (more help when the player gave no direction). θ is within Minecraft's 10–90° range. Values are not from a game source.
  3. Score = angle_error × w1 + distance × w2 (+ optional low-HP bias; none in PvP). Pick the minimum.
  4. Snap partially: final = slerp(d, dir_to_target, s) with s ≈ 0.5–0.7, or full snap only for melee within close range. Never snap through walls, and never beyond max range.
  5. If no candidate, fire exactly along d. Manual drag-aim on the button (if implemented) gets θ ≈ 5–10° or no assist, matching Brawl Stars' "manual = precision" philosophy.
- **PvP fairness:** keep assist identical for all touch players. Weaken or disable it for keyboard/mouse and gamepad, or reduce it in mixed lobbies. Never auto-target out of range or off-screen. Prefer "closest to aim direction" over "lowest HP" in PvP, so assist doesn't do target-focus decisions for the player. Expose an "aim assist strength: off / low / standard" option. Dash direction should not be assisted (movement must stay predictable). This follows the project's "fast but readable" feel goal.
- Show a short aim indicator (line/arc) while a button is held, and possibly a 1-frame target highlight on tap. This makes the snap legible to the attacker and to opponents watching, and avoids "I didn't aim there" frustration.

### Gaps
- No published numeric aim-assist values from Brawl Stars, Wild Rift, MLBB or CoD Mobile (cone angles, snap strengths). These are proprietary. Values above are design inferences.
- Did not access the GDC talks for concrete tuning numbers.

---

## 4. Combining direction + button to multiply actions without exceeding 4 buttons; avoiding accidental inputs

### Takeaway
Apple explicitly recommends **folding variants into one control** via tap / double-tap / touch-and-hold. MOBAs and Brawl Stars add **drag-on-button** for aiming and a **cancel zone** for aborting. The main accidental-input risk is a tap being read as a drag (too small a tap/drag threshold). Mitigate it with a movement threshold, a dead zone on the button-stick, and a cancel gesture.

### Cited Findings
- Apple HIG: "Combine functionality into a single control… Leverage gestures such as double tap and touch and hold to provide different variations of the same action, such as touch and hold to use a special powered up version of an attack." It suggests combining e.g. walking and sprinting in one control, and redesigning mechanics that need simultaneous or sequential multi-button presses. — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls)
- Apple HIG: reduce overlay controls by using in-game gestures where possible (e.g. tap objects directly). — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls)
- Brawl Stars / Wild Rift: tap = quick/auto cast, press-and-drag outward = aim, release = fire. Wild Rift's "Alternative" cancel method cancels when you drag outside the ability's range. One guide notes the default method is better for long-range abilities because cancelling them otherwise needs a long drag. — [Pocket Tactics](https://www.pockettactics.com/brawl-stars/download), [Yahoo/Dot Esports](https://sg.news.yahoo.com/how-to-wild-rift-controls-button-layout-settings-pro-134837982.html)
- A too-low button dead zone makes "minor finger movement … interpreted as aiming during a tap cast". — [Wild Rift settings (search summary)](https://dotesports.com/?p=334550)
- Dead Cells uses "swipe to dodge", a gesture in place of a button. — [Dead Cells App Store](https://apps.apple.com/gb/app/id1389752090)
- The Godot VirtualJoystick exposes `tapped()` vs `flicked(vector)` vs `flick_canceled()`. That gives a ready-made tap / drag-release / cancel distinction for a button-stick. — [Godot docs (latest): VirtualJoystick](https://docs.godotengine.org/en/latest/classes/class_virtualjoystick.html)

### Inferences
- Concrete mapping that stays at 4 buttons (each item is a design proposal):
  - **Attack:** tap = attack toward stick/facing direction with aim assist. Stick direction may select a variant (up = anti-air, down = ground/air-down), with wide sectors (e.g. "up" = 60°–120°) so imprecise thumbs still land the intended move. Optional: hold ≥ 250–300 ms = charged/heavy attack (Apple's touch-and-hold pattern). If the game feel must stay fast, prefer no charge on Attack, to avoid delayed light attacks.
  - **Special:** tap = auto/assisted aim. Press-and-drag beyond ~15–20 % of the button-stick radius (≈ 10–14 CSS px) = manual aim with preview line. Release = fire. Drag back into the centre (Godot `flick_canceled`) or onto a small "X" cancel zone = abort.
  - **Dash:** tap = dash in stick direction (facing if idle). Do not overload it with aim assist. Consider an optional "swipe on right side = dash" accessibility toggle (Dead Cells style), since it costs no button.
  - **Jump:** tap = jump. Hold = higher jump (variable jump height via hold duration is standard platformer practice and costs no extra button). Do **not** map jump to "stick up", to avoid accidental jumps while aiming upward. This is a common platformer tradeoff, not sourced here.
- Accidental-input safeguards: (a) tap vs drag threshold of ≥ 10 CSS px or ~15 % radius. (b) Buffer inputs briefly (e.g. 100–150 ms) so a press slightly before an attack ends still registers. This matches the project's fast-but-readable feel but is not sourced. (c) Ignore touches that start in the top HUD band or within the safe-area margins / home-indicator zone. (d) Lock each touch to the control it started on (finger-ID tracking), so sliding the thumb from Attack onto Jump doesn't trigger Jump. Optionally allow "slide-over" only between Jump and Attack if playtests want it. (e) Avoid double-tap gestures for core actions, because double-tap competes with browser zoom on iOS (section 5) and adds latency.
- What would exceed 4 buttons: a separate Block/Parry, Pick-up/Interact, Ultimate, Emote, or Taunt button. Route interact via context (auto-pick-up, or attack while overlapping) and emotes via a top-of-screen menu (Apple: secondary controls at top). Merge "Ultimate" into hold-Special once its meter is full.

### Gaps
- No sourced numeric thresholds (ms for hold, px for drag) from shipped mobile games. All timing/distance values above are inferences to be playtested.
- No sourced evidence on how platform fighters on mobile (Brawlhalla, Smash-likes) map directional attack variants on touch.

---

## 5. Mobile browser realities (iOS Safari, Android Chrome) and Godot 4 web export on iOS

### Takeaway
On **iPhone there is still no element Fullscreen API** (as of a March 2026 WebKit bug) and **no orientation lock**. The only near-full-screen route is **"Add to Home Screen"**: standalone display, and since iOS 26 every Home-Screen site opens as a web app by default. Android Chrome supports `requestFullscreen()` followed by `screen.orientation.lock('landscape')`. Godot 4 web must use the **Compatibility renderer (WebGL 2)**, single-threaded export (the default since 4.3, and it fixes most Apple playback issues), and sample-based Web Audio unlocked by a user tap. Expect iOS memory-pressure reloads and the Safari 60 fps cap. Touch handling needs `touch-action: none` on the canvas and correct Godot touch/mouse-emulation settings for multitouch.

### Cited Findings
**Fullscreen and orientation**
- iPhone lacks the Fullscreen API for non-video elements. A March 2026 WebKit report was closed as a duplicate of the 2020 bug "iPhone is missing support for the Full Screen API". The API exists (prefixed) on iPadOS. — [WebKit bug 310661 (2026)](https://bugs.webkit.org/show_bug.cgi?id=310661), [WebKit bug 206854](https://www2.webkit.org/show_bug.cgi?id=206854), [firt.dev: Fullscreen supported iOS 8.0+ on iPad only](https://firt.dev/notes/pwa-ios/)
- History: Apple staff said the Fullscreen API worked on iPhone in Safari 17.2 beta. It was then disabled again from 17.2 beta 3 / 17.4 beta "to deal with the identified issues". — [Apple Developer Forums thread 133248](https://developer.apple.com/forums/thread/133248?page=3)
- caniuse lists Safari iOS as "partial" for `requestFullscreen` through 27.2. This conflicts with the bug reports, and likely reflects video-only fullscreen. — [caniuse: requestFullscreen](https://caniuse.com/mdn-api_element_requestfullscreen)
- Orientation lock: Safari throws SecurityError because locking is only allowed in fullscreen. On iPhone that is impossible, so lock fails (bug resolved WORKSFORME). The web-features explorer marks Safari/iOS lock as unsupported. caniuse data is inconsistent. — [WebKit bug 257695](https://bugs.webkit.org/show_bug.cgi?id=257695), [web-features: screen-orientation-lock](https://web-platform-dx.github.io/web-features-explorer/features/screen-orientation-lock/)
- The manifest `orientation` member is **not supported** on iOS. The Screen Orientation API is "partial" since iOS 16.4 (read `screen.orientation`, no lock). — [firt.dev (updated 13 Oct 2026)](https://firt.dev/notes/pwa-ios/)
- Chrome for Android supports `screen.orientation.lock()` (after entering fullscreen). The W3C spec example calls `requestFullscreen()` first, then `lock('landscape')`. — [caniuse: ScreenOrientation.lock](https://caniuse.com/mdn-api_screenorientation_lock), [W3C Screen Orientation](https://www.w3.org/TR/2022/WD-screen-orientation-20221007/)
- Godot: fullscreen/cursor capture must be requested from an input-event callback (`_input` / `_unhandled_input`), not polled. — [Godot docs 4.7: Exporting for the Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)

**PWA / Add to Home Screen (iOS)**
- iOS display modes: `standalone` supported since 11.3. `fullscreen` is not supported and falls back to `standalone`. `minimal-ui` falls back to `browser`. The `black-translucent` status-bar meta is "still the only way to get a fullscreen app". `apple-mobile-web-app-status-bar-style` has been discouraged since iOS 15 in favour of `theme-color`. — [firt.dev](https://firt.dev/notes/pwa-ios/)
- Since iOS/iPadOS 26, any site added to the Home Screen opens as a web app by default, even without a manifest or the `apple-mobile-web-app-capable` meta. Users can turn "Open as Web App" off. — [firt.dev](https://firt.dev/notes/pwa-ios/), [heise, iOS 26 web app change](https://heise.de/-10749652)
- Bug (Sept 2024): fullscreen PWAs do not hide the navigation bar (home indicator). — [WebKit-unassigned list, bug 280181](https://lists.webkit.org/pipermail/webkit-unassigned/2024-September/1186004.html)
- A Godot 4.3 forum thread on iPhone fullscreen suggests injecting the web-app meta tags via the export's "Head Include" field and asking users to add the game to the Home Screen. — [Godot forum: Full screen issue on iPhone](https://forum.godotengine.org/t/full-screen-issue-with-web-export-in-godot-4-3-when-viewed-on-iphone/77672)
- Godot's PWA export option adds icons, display mode and orientation settings plus a service worker for offline loading. Its orientation setting won't be honoured by iOS, per firt.dev above. — [Godot docs: Exporting for the Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- Installed-app storage is not shared with Safari (progress and saves made in the Safari tab won't appear in the Home Screen app). — [firt.dev](https://firt.dev/notes/pwa-ios/)
- Screen Wake Lock is supported since iOS 16.4, and for installed web apps since 18.4. Gamepad API since iOS 10.3. Pointer Events since 13.2. WebGL 2 since iOS 15. WebGPU since 26. Pointer Lock and Vibration are not supported. — [firt.dev](https://firt.dev/notes/pwa-ios/)

**Safe areas / notch**
- `env(safe-area-inset-*)` insets are 0 unless `<meta name="viewport" content="…, viewport-fit=cover">` is set. — [WebKit: Designing Websites for iPhone X](https://webkit.org/?p=7929) (via search summary), [Flutter breaking-change note on viewport-fit=cover](https://docs.flutter.dev/release/breaking-changes/viewport-fit-cover-safe-area)
- WebKit bug: left/right safe-area insets can be non-zero in landscape even without `cover`. — [WebKit bug 272779](https://bugs.webkit.org/show_bug.cgi?id=272779)
- Reported iOS 27.2 regression: WKWebView loses left/right safe-area margins on physical devices. This affects WKWebView wrappers; Safari itself is unconfirmed. — [Apple Developer Forums 853762](https://developer.apple.com/forums/thread/853762)
- Apple: don't overlap the Home indicator or Dynamic Island with controls. — [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/game-controls)

**Zoom, scroll, long-press, tap delay**
- `touch-action: manipulation` removes the double-tap delay (WebKit "More Responsive Tapping on iOS"). `touch-action: none` on the canvas plus JS input handling is the recommended approach for game canvases. — [WebKit blog](https://webkit.org/blog/5610/more-responsive-tapping-on-iOS/), [MDN touch-action](https://developer.mozilla.org/Web/CSS/touch-action), [three.js forum](https://discourse.threejs.org/t/problems-with-running-3d-web-apps-games-on-iphones/9468)
- Viewport-meta `user-scalable=no` / `maximum-scale` does not reliably block zoom on iOS. iOS 10+ changed interaction behaviours to allow zoom for accessibility (WebKit post "New Interaction Behaviors in iOS 10"; not re-fetched here). Developers report double-tap zoom still occurs with meta tags. — [WebKit: New Interaction Behaviors in iOS 10](https://webkit.org/?p=7367), [PlayCanvas forum](https://forum.playcanvas.com/t/cannot-disable-double-tap-zoom-ios/25015), [dev.to](https://dev.to/jasperreddin/disabling-viewport-zoom-on-ios-14-web-browsers-l13)
- iOS-specific `gesturestart` → `preventDefault()` blocks top-level pinch. — [Processing forum](https://discourse.processing.org/t/disable-pinch-zoom-on-mobile/36100), [Apple: Safari Handling Events](https://developer.apple.com/library/safari/documentation/appleapplications/reference/SafariWebContent/HandlingEvents/HandlingEvents.html)
- 2020 WebKit bug: `touch-action: none` didn't prevent double-tap zoom on absolutely positioned elements. Current status unknown. — [WebKit bug 218015](https://bugs.webkit.org/show_bug.cgi?id=218015)
- If any element has `touch-action: pinch-zoom` / `manipulation`, iOS may auto-zoom when tapping small text inputs. — [search summary of dev reports](https://dev.to/jasperreddin/disabling-viewport-zoom-on-ios-14-web-browsers-l13)

**Frame rate / latency**
- Safari on iOS caps page rendering near 60 fps by default via the "Prefer Page Rendering Updates near 60fps" feature flag. Users can disable it under Settings → Apps → Safari → Advanced → Feature Flags to get 120 Hz on ProMotion. Reports differ by device (iPhone 16 Pro reportedly still stuck) and by context (WKWebView not affected; Home Screen app behaviour mixed). — [WebKit bug 173434](https://bugs.webkit.org/show_bug.cgi?id=173434), [WebKit bug 272226](https://bugs.webkit.org/show_bug.cgi?id=272226), [iphone-ticker.de (iOS 26 instructions)](https://www.iphone-ticker.de/promotion-im-web-freischalten-so-nutzt-safari-die-volle-bildrate-271471/)

**Godot 4 web export specifics**
- Godot 4 web targets only **WebGL 2.0 via the Compatibility renderer**. Forward+/Mobile renderers and WebGPU are unsupported. C# projects cannot export to web. Godot's docs note Safari has WebGL 2 issues that other browsers don't and recommend Chromium/Firefox. Web exports on mobile perform below native, so use feature tags for low-end settings and a stripped custom export template. — [Godot docs 4.7: Exporting for the Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- **Single-threaded** is the default and preferred web export since 4.3 (no COOP/COEP headers needed). Threaded builds require `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp`. — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- Godot devs: "Apple devices (macOS and iOS) were long known to have issues when playing Godot Web exports… when you do export your game single-threaded, these issues fortunately disappear." Safari may still reload heavy pages with "this webpage is using significant memory". — [Godot blog: Web export in 4.3](https://godotengine.org/article/progress-report-web-export-in-4-3/)
- Audio: since 4.3 the web default is **Sample** playback via Web Audio. It has no AudioEffects or reverb/doppler, positional audio may be unreliable, and only WAV/Ogg/MP3 can be samples. Register samples during loading (`AudioServer.register_stream_as_sample()`) to avoid spikes. Stream playback restores features but adds latency. Single-threaded Stream audio garbles on low-end devices because "audio rendering is tied with the frame rate". — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html), [Godot blog 4.3](https://godotengine.org/article/progress-report-web-export-in-4-3/)
- Autoplay: browsers block audio until a user gesture. Use a "tap to start" splash. — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- Community iOS reports: no audio when the iPhone is in silent mode (4.3). Random crashes/reloads after 1–3 min on iOS Safari/Chrome with 4.4.1 and 4.5 dev (GitHub #107390), reported working in 4.5 beta 2. WebGL context loss on iOS 18 (4.3). iOS 15.8 too old for current Godot web builds. — [forum: silent mode](https://forum.godotengine.org/t/iphone-web-app-no-audio-in-silent-mode-using-4-3/77674), [forum: sounds crash (4.5 dev5)](https://forum.godotengine.org/t/sounds-crash-my-web-game-on-mobile-browser-godot-4-5-dev5-html-export-on-itch/113237), [forum: WebGL context loss iOS 18](https://forum.godotengine.org/t/webgl-context-loss-and-app-crash-in-godot-4-3-exported-web-on-ios-browsers/81024), [forum: iOS 15.8](https://forum.godotengine.org/t/html5-export-doesnt-work-on-ios-15-8/142529) (anecdotal)
- Gamepads are detected only after a button press, and mappings may be wrong. `user://` persistence needs IndexedDB (fails in private mode). — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- **Multitouch in Godot:** mouse events don't support multitouch. Virtual-joystick assets recommend `emulate_mouse_from_touch = off` and `emulate_touch_from_mouse = on`. With mouse emulation off, standard `Button`/Control UI stops reacting to touch (reported in 4.6.1, said to be intended). Touch controls must then be built on `InputEventScreenTouch` / `InputEventScreenDrag` with per-finger `index`. — [Godot forum: Multitouch with UI buttons (4.6.1)](https://forum.godotengine.org/t/multitouch-with-ui-buttons/133982), [Virtual-Joystick-Godot README](https://www.GitHub.com/MarcoFazioRandom/Virtual-Joystick-Godot)
- Built-in `VirtualJoystick` Control exists in the 4.7 dev docs. Third-party "Virtual Joystick DX" supports 4.6+. — [Godot docs latest](https://docs.godotengine.org/en/latest/classes/class_virtualjoystick.html), [Godot Asset Store](https://store.godotengine.org/asset/repechul/virtual-joystick-dx/)

### Inferences
- **iPhone flow:** detect `display-mode: standalone` via media query. In a Safari tab on iPhone, show a one-time "Add to Home Screen for full-screen play" hint with Share → Add to Home Screen steps (on by default in iOS 26). In portrait, show a "rotate your phone" overlay, since orientation cannot be locked. On Android Chrome, call `requestFullscreen()` and then `screen.orientation.lock('landscape')` inside the "Tap to play" handler, which also unlocks audio (one gesture, three purposes).
- **HTML/CSS for the Godot export** (via a custom HTML shell or Head Include): `<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">`; `theme-color`. On `html, body, canvas`: `touch-action: none; overscroll-behavior: none; user-select: none; -webkit-user-select: none; -webkit-touch-callout: none;`. Fix body position/height at 100 % / 100dvh. Add JS `gesturestart`/`gesturechange` `preventDefault`, and a `contextmenu` `preventDefault`. The `-webkit-touch-callout`/`user-select` and `dvh` items are standard practice but were not verified by a source in this session.
- **Safe area:** read `env(safe-area-inset-left/right/bottom)` in the HTML shell and pass the values to Godot (e.g. via `JavaScriptBridge`) to offset the stick spawn region and the button cluster. Also inset the bottom for the home indicator. Godot's own `DisplayServer.get_display_safe_area()` behaviour on web was not verified.
- **Performance budget:** design for 60 fps on iPhone Safari (the default cap), with Compatibility renderer settings, a low particle count and a modest canvas resolution, because Safari reloads the page under memory pressure. Keep audio as short WAV/Ogg samples pre-registered at load. Warn players that the hardware mute switch silences the game on iPhone.
- **Multitouch:** implement the stick and buttons on raw `InputEventScreenTouch/Drag`, keeping a dictionary `finger_index → control`. Don't rely on `Button` nodes with mouse emulation, because they break simultaneous move + attack.
- **Haptics:** Android only (`navigator.vibrate`). Skip the iOS switch hack, which is fragile and reportedly patched in 26.5.

### Gaps
- No measured end-to-end touch-to-photon latency numbers for iOS Safari vs Android Chrome found.
- Did not confirm whether `touch-action: none` fully prevents double-tap zoom on current iOS 26 Safari (2020 bug status unknown). Device testing is needed.
- Did not verify current (4.5/4.6/4.7 stable) Godot web behaviour of `DisplayServer.get_display_safe_area()`, HiDPI scaling, or whether the default HTML shell already sets a viewport meta that would override `viewport-fit=cover`.
- The iOS 26.5 "switch haptic patched" claim comes only from a library README and is unconfirmed.
- Android Chrome: no source found on gesture-navigation edge-swipe conflicts (back gesture from left edge) with a left-side floating stick. Inference: keep the stick spawn zone ≥ ~20–24 px from the left edge, and test on gesture-nav devices.
