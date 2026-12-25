# Pally Buffs Forever

Version 0.2.57 for WoW Forever 1.60.1. This standalone addon ports the Homie Raids Blessings planner and widget. The widget uses the TBC visual style and the Expressway font supplied by Details. PBF clients in Auto mode can share assignments directly. PallyPower is optional.

## Changelog

### 0.2.57 · Stable assignments across all classes

- PBF keeps each group member’s last confirmed spec while it refreshes talent data. This prevents brief switches to class defaults after combat. The same protection applies when your own talents are temporarily unreadable.
- A confirmed spec change or a new group role still updates the plan. Players whose builds haven’t been identified yet keep their usual fallback priorities.

### 0.2.56 · Melee Hunter buffs after combat

- Buff All and the Hunter flyout keep the last confirmed melee build while PBF reinspects the same Hunter. An incomplete talent scan no longer switches Might to Wisdom. A complete scan can still confirm a switch to ranged.
- If your blessing briefly loses its caster name after combat but keeps the same spell and expiration time, PBF waits for the existing 0.65-second recheck before offering a different blessing. A new timer or a named caster takes effect immediately.

### 0.2.55 · Combat flyouts and Might assignments

- Left-click a bright player name in a class flyout during combat to cast the single blessing prepared before the pull. You can rebuff someone even if their last known timer still looks healthy. Dim names have no prepared cast. Temporary swaps that need a fresh check wait until combat ends.
- Buff All now uses the identified caster when WoW gives conflicting ownership information. Another Paladin’s Kings can no longer be mistaken for yours in that case and block your assigned Might.

### 0.2.54 · Post-combat blessings

- Buff All now gives WoW up to 0.65 seconds to confirm that a previously healthy blessing is missing after combat. This prevents a brief Wisdom prompt when everyone is still buffed. Expired blessings and scheduled refreshes still show immediately.
- When combat prevents Buff All from checking coverage, the button shows **In Combat**. It still shows **Last Seen** for previously verified coverage and **Unknown** for unreadable players outside combat.

### 0.2.53 · Druid and Shaman class fallbacks

When no spec or role rule applies, Druids and Shamans now have Might as their third choice in every profile. World, Dungeon and Raid use Wisdom, Kings, then Might. PvP uses Kings, Wisdom, then Might. Spec priorities and saved overrides are unchanged.

### 0.2.52 · Protection Paladin priorities

Protection Paladins now default to Wisdom, Kings, then Might in the open world and dungeons. This applies both solo and in outdoor parties. Raid and PvP priorities are unchanged. Your saved priorities still take precedence.

### 0.2.51 · Campfire buffs

We’ve temporarily removed automatic campfire buff detection from other players’ tooltips. WoW can show your own campfire buffs when you inspect someone else, which caused PBF to skip needed blessings or recommend the wrong ones. We’ll bring this feature back once Blizzard fixes the issue.

PBF still detects your own campfire buffs. Group members using this update automatically share Fish Bowl, Mana Well and Lodestone coverage with PBF Paladins. Everyone else gets the usual blessing priorities.

## Cast from the widget

- The sweep on **Buff All** follows your global cooldown, including aura and Righteous Fury clicks and spells cast from your action bar. It remains visible when fully buffed. Only a confirmed widget cast advances the buff queue.
- Out of combat, each **Buff All** click checks range again and tries the next reachable buff. Once the client accepts a cast request, additional clicks wait for its result. A confirmed cast moves the queue forward. A failed cast stays pending for a retry. Right-click uses a normal blessing when available. The reminder shows the buff's remaining duration. A successful cast shows a global cooldown sweep, or a short confirmation sweep if cooldown timing is unavailable.
- In combat, **Buff All** can cast the spell and recipient prepared before the pull. If no queued cast is in range before the pull, it can still prepare a pending blessing for when its recipient comes into range. Its icon turns red when the prepared left-click target is out of range and clears when they come back into range. If the client cannot verify range, the icon keeps its last tint. A red X after a confirmed cast indicates that the queue will advance after combat.
- In World, Dungeon and Raid groups with two fully trained Paladins, Auto gives the Paladin without PBF Greater Kings on every class when that meets everyone's top two priorities. If a different blessing is needed for one class, Auto looks for a shared choice and handles the individual exceptions. A Protection Paladin can receive Kings from anyone.
- With three or more fully trained Paladins, Auto prefers one caster each for Greater Kings, Greater Might and Greater Wisdom in World, Dungeon and Raid groups. It gives these jobs to Paladins outside PBF first. Extra Paladins can have no regular blessing assignment. PBF skips them when you click Whisper. All-PBF raids can still share the Wisdom job.
- In World and Dungeon groups, each caster covers the classes that need their blessing. Available PBF users handle individual exceptions first. In raids, a Greater may give some players an optional extra blessing. Pins, custom priorities and spell availability still apply.
- With four or more Paladins, an unassigned Auto user can help when a named caster has used their slot on a different blessing and only one required blessing is missing. Buff All offers a single outside combat and checks the buffs again on click. This temporary correction leaves the shared plan and whispers unchanged.
- When a mixed class needs several of the same buff, Buff All can open with a Greater and follow with singles on the exceptions. It checks for existing overrides again on click and uses singles if it cannot safely group the casts.
- Outside raid instances, PBF reads your own Camp Benefits. Group members running PBF 0.2.51 or newer can share their own blessing equivalents and remaining time automatically with grouped Paladins. PBF requires a matching active Camp Benefits aura. For everyone else, it follows normal priorities unless WoW exposes an individual effect directly. Fish Bowl covers Kings, Lodestone covers Might and Mana Well covers Wisdom. PBF uses single blessings when a Greater would also hit a classmate with the matching benefit. Timers include detected camp coverage and `/pbf debug` labels it as campfire. PBF needs a readable benefit to count it.
- If someone gains the matching camp benefit after you blessed them, Auto can now replace your regular or Greater blessing with the next missing priority. For example, if a Rogue gains Lodestone after you cast Might, Buff All can offer single-target Kings. These swaps require an out-of-combat click. Your normal priorities resume when the benefit expires or you enter a raid instance. Manual assignments and pins stay in place.
- Auto works when you're the only PBF user. Across all nine classes, it checks each player's Kings, Wisdom and Might against their priority order. If another Paladin has used their slot on a different blessing, Buff All can fill the gap with a single-target cast out of combat. It can follow a three-Paladin rotation and rechecks the live evidence on click. Manual settings and explicit pins stay in place.
- If messages are blocked, Auto requires a named caster for swaps. If the only other Paladin does not respond to a successful check, WoW's explicit confirmation that the buff is from another player can also free your slot. Unknown ownership alone never triggers a swap.
- **Missing Buffs** means there are gaps in the group plan and your queue has no required cast. Hover Buff All to see up to four missing blessings with recipients and suggested casters. If you already supplied a higher-priority blessing, a second cast from you would replace it. Another Paladin needs to fill the gap. **Fully Buffed** requires the planned blessings to be present, including those assigned to other Paladins. Restricted battlegrounds use the separate checks below.
- Your regular and Greater Blessings are due with 10 minutes left. Righteous Fury is due with 7 minutes left when the widget tracks it. Missing buffs are due immediately.
- When two assigned Paladins swap blessings in Auto, the blue border, player row and class timers follow your live assignment. For example, if the other Paladin supplies Kings on a ranged Hunter, fill Wisdom while Kings remains active, even in its final ten minutes. The Group Plan stays unchanged. Use `/pbf debug` to compare the plan with the last observed blessings and casters.
- **Class tiles** show the lowest live timers. **Prefer single blessings when enough** defaults to On in Widget settings. Turn it Off to let left-click prefer a usable Greater Blessing for one player when the class assignments are safe. Right-click uses a regular blessing. Hover a tile for the class roster and blessing timers. The blue border around a blessing icon marks your assignment. Left-click a player row to cast a single blessing without changing your target. In combat, bright names have a prepared cast and dim names are unavailable. The spell stays fixed until combat ends, even if the timer expires. A prepared cast follows a named group member across slot changes. During combat, class tiles, the flyout and a prepared blessing on **Buff All** continue counting down from the last confirmed expiration. **Last Seen** means the group has not been checked again since combat began. A dispel or refresh can change the actual buff before the next scan. An observed death clears that player's timers.
- If a dungeon teammate's buffs become unreadable before the pull, their confirmed timers keep counting down. **Unknown** means PBF cannot verify coverage and has no required cast queued. A question mark indicates unavailable data. Only live scans drive new cast decisions. PBF never starts a countdown from an assumed duration.
- **Aura and Righteous Fury** follow the current plan. The World and Dungeon profiles favor Retribution Aura for Protection Paladins, with Devotion Aura as the next choice. Righteous Fury Auto tracks the buff when your detected spec is Protection or your group role is Tank. Tank and Off overrides are in the Widget tab.
- A Righteous Fury refresh can update the widget during combat. If Fury was the prepared Buff All spell, the large button shows **RF Cast** and the red X until it can advance or Fury needs refreshing again.
- The widget checks the Paladin’s own aura bar when the client exposes it. If the prepared aura is already active in combat, a red X over **Buff All** indicates that the button will advance after combat.
- Open **Group Plan** to use **Scan** or **Push now**. **Scan** refreshes specs and keeps the last valid detection while inspections run. **Push** publishes the current assignment plan when the game permits it. Both actions report their progress in local chat.
- Hover over the widget or move directly into the space above **Buff All** to reveal **Whisper**. The button touches the top of the widget so you can move between them at any speed. In **Widget → Whisper button**, choose **Show on hover** (default) or **Always visible**.
- **Whisper** sends a private assignment on click outside combat. PBF skips players who confirmed the shared plan. A typical message reads “[Pally Buffs Forever] Hey! Can you cover Greater Kings on every class?” Long assignments split into numbered messages up to 255 bytes each. The button shows how many Paladins were whispered and prevents double clicks for two seconds.
- Drag the dot to move the widget. Right-click it for settings, lock, orientation, and scale.

## Battlegrounds

When WoW restricts general aura scans, PBF checks each rank of Kings, Wisdom and Might separately. Readable blessings keep their normal timers, refresh reminders and dispel detection. If a blessing is visible but its timer is hidden, PBF waits for it to disappear before suggesting a recast.

For hidden assignments, **Buff All** and class tiles let you cast out of combat. PBF advances on confirmed casts. A Greater counts for in-range classmates for this pass. Completed tiles dim and hidden timers stay blank. PBF cannot detect hidden dispels or expirations. To rebuff, hover the class and click the player's row.

If PBF sees a teammate die during combat, it clears their previous cast. Once you're out of combat and they're alive and visible again, their class tile lights up for a rebuff unless WoW shows the blessing is already active.

PBF checks your aura bar separately. If WoW also hides your stance, only the aura tile can toggle it. Normal timers and automatic checks resume when WoW reveals buffs again.

Run `/pbf debug` out of combat. The final **BG readable** line shows how many visible, living players PBF could check for each blessing. Kings 10/10 means all ten could be checked, even if none had Kings.

## Set priorities and assignments

Use `/pbf` or `/pallybuffs` to open settings. In **Priorities**, select a class and a profile. Click a blessing icon to change its rank or remove it, or click **+** to add a blessing. Edit the class fallback or individual specs, and reset either a row or the profile. The addon selects the profile automatically from the current activity unless you specify one.

The blessing plan uses detected talents first and uses the group role when the spec is unknown. The Tank role also distinguishes Bear from Cat within the Feral tree. The class fallback applies when neither rule matches. Saved priority orders take precedence within their profile.

Profile-specific edits take precedence over defaults. All Warriors get Kings before Might. Feral Cats and dedicated melee Survival Hunters get Kings, Might, Wisdom. Ranged and hybrid Hunters get Wisdom, Kings, Might. Hunters use this order until melee Survival is confirmed. Retribution Paladins and Enhancement Shamans also get Wisdom, Kings, Might. Protection Paladins get Wisdom, Kings, Might in World, Dungeon and PvP, and Kings, Wisdom, Might in Raid. With two fully trained Paladins using the PvE defaults, the non-PBF Paladin keeps Greater Kings when a second Retribution spec is detected. The PBF user covers Wisdom on both Paladins.

The **Group Plan** grid includes Auto and Manual modes. Large icons show Greater Blessings. Small icons show individual blessings. Dimmed icons are projections for classes outside the group. Click a player to pin a blessing or select a caster. In Manual mode, left-click, right-click, or scroll over a class slot to cycle its blessing. Click an aura icon to change its assignment. The grid and player pins have separate reset buttons.

**Direct PBF sync** works in Auto mode even with PallyPower sync turned off. Use 0.2.44 or newer on each client for optional Greater coverage and plan receipts. Older clients may reject plans with extra blessings or still get a whisper. PBF shares learned blessings, auras and spec over the group addon channel. The group leader has first choice as coordinator, followed by assistants, then other participating Paladins in name order. The coordinator shares one plan with priorities, class assignments, individual exceptions and auras. Group Plan shows who you're following. Your saved priorities stay local. A conflicting local pin prevents adoption of that plan. Use Manual to manage your own assignments.

Live coverage still guides each click. If you already supplied the other PBF user's blessing, keep it while they fill the gap. Older clients that answer discovery can still be identified. After a brief wait, Auto uses their visible casts to find gaps. Use `/pbf debug` to see peer status and plan ownership.

**PallyPower auto-sync** elects one eligible publisher for the Forever build of PallyPower. The addon publishes class, per-player, and aura assignments, removes stale managed overrides, and leaves unmanaged assignments in place. Other PallyPower clients apply their own leader, assist, and Free Assign permissions. When no direct PBF plan is active, a follower with PallyPower loaded reads its accepted assignments for casting. Pushes deferred by combat or messaging restrictions retry when permitted.

## Commands

| Command | Action |
|---|---|
| `/pbf widget` | Show or hide the widget |
| `/pbf rescan` | Refresh talent and capability detection |
| `/pbf push` | Push the assignment plan |
| `/pbf auto` / `/pbf manual` | Select assignment mode |
| `/pbf kings <paladin> on\|off\|clear` | Set or remove a Kings capability override |
| `/pbf sim` | Toggle a 40-player example with casting and sync disabled |
| `/pbf debug` | Print the plan, spec detection, peer responses, temporary casts, and a read-only sync summary |

## Verification

Ordinary group buff changes are checked in batches. A change to a different aura can leave the existing plan and buttons intact. A rotating check revisits raid members within about four seconds while the widget is visible, with a full check every 15 seconds or sooner for thresholds and roster changes. Restricted battlegrounds keep their separate scan rules.

For an offline comparison, run `lua tests/forever_memory_bench.lua . 20 copy` and repeat with 40. This measures cumulative temporary Lua allocations in a simulated workload, including a fresh copy of mock aura records on each read. Retained memory is measured separately after collection. Live WoW peak memory and frame times depend on the client and group.

Offline tests use mocked Forever APIs and separate PBF clients. In-game appearance, live spell casts and reception across live clients still require verification. Live queue updates and group aura polling pause in combat.
