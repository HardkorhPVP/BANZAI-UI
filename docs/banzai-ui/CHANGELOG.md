# Changelog

## 1.6.0 - The EllesmereUI edition's features, Retail and WoW Forever

**New on Retail and WoW Forever**
- **Class resource bars** (BANZAI > CLASS RESOURCE): your class resource in BANZAI's own art - pips for a counted resource, the class art around the power bar otherwise. Size 50 - 200 %, a switch per class, hide out of combat, ElvUI's mover "BANZAI Class Resource", `/banzai resource`. ElvUI's own class bar is off while BANZAI's shows; style **Normal** gives it back.
- **Player bars** (APPEARANCE > PLAYER BARS): Player health in class colour or BANZAI pink, the bar fill, class frames or the neutral BANZAI frame.
- **Shotokan, Shotokan Ghost and Shotokan Split** (UNIT FRAMES > FRAME STYLE): new Player layouts - one block of resource bar, class emblem and health bar in the same class art. BANZAI CLASSIC stays the default. `/banzai frame shotokan | ghost | shotokansplit`.
- **Target visibility** (APPEARANCE > TARGET VISIBILITY): a ring and an arrow on your target's nameplate (three arrow styles, six glow colours), a ring on your focus, the target's nameplate bigger and the other enemy plates fainter, nameplate height 12 - 40, rings on arena enemy frames. `/banzai target`.
- **Meters** (LAYOUT > DETAILS): the meter style **BANZAI Weave**, the meters reset by themselves at a new dungeon, raid, battleground or arena round (never in combat), and Details windows 3 and up closed while BANZAI's frame stands. `/banzai meter reset | autoreset | extra`.
- **Automatic setup**: BANZAI applies itself once on each character the first time it logs in, then asks one reload question. A character you restored stays off until you apply again. `/banzai autoapply on | off`, `/banzai reloadprompt on | off`.
- **Conflicts**: BANZAI does not run beside the EllesmereUI edition of BANZAI UI, SuperVillian: Midnight Effect UI, or EllesmereUI with a frame module, and says why; EllesmereUI without one and Saybrr UI are a warning.
- **BanzaiSland is included**: the zip has a third folder, `BanzaiSland` (BanzaiSland 1.1.0). Its BANZAI SLAND launcher opens these settings; `/banzai status` shows its line. A standalone BanzaiSland from CurseForge / WowUp can be removed - its settings are kept.

**WoW Forever** ([WOW-FOREVER.md](WOW-FOREVER.md))
- Everything above runs on WoW Forever too. `/banzai forever` lists each feature as on or off for your character.
- The class resource bar goes by your class and the talent tree with the most points: Warrior (Rage, every tree), Rogue (Combo Points, every tree), Druid (Feral Combat: Combo Points; Restoration: Mana), Mage (Fire, Frost: Mana), Priest (Discipline, Holy: Mana), Shaman (Restoration: Mana). Every other class and tree keeps ElvUI's own class bar - BANZAI does not guess.
- The automatic setup waits until every required component is ready on WoW Forever.
- The 1.5.3 filled chat / Details layout stays Retail only.

**Compatibility**
- Retail 12.1.7 and 12.1.5 (Interface 120107, 120105) and WoW Forever 1.60.1 (Interface 16001): one download.
- Requires ElvUI and JiberishMedia, as before.

## 1.5.3 - Chat and Details

**Chat ([CHAT.md](CHAT.md)) - Retail / Midnight**
- The chat text now fills the inside of the bamboo CHAT frame (about 30 % more room); the frame itself is unchanged.
- The chat tabs (General, Loot / Trade, your own) stand on the frame's top border beside the CHAT title, in the title's font at half its size, with a dark outline and nothing behind the letters.
- The selected tab is fully opaque, the others half opaque and brighter under the pointer; a long tab name is shortened and shown whole in its tooltip.
- The CHAT frame's top border sits slightly lower, in line with the tabs.
- The tabs are the game's own: click, right-click menu, drag, scrolling and the edit box work as before.

**Details ([DETAILS.md](DETAILS.md)) - Retail / Midnight**
- The DAMAGE and HEALING meters fill the inside of their frame: wider, slightly taller, ten rows instead of nine, the same padding on both sides.
- The frame, the titles and the centre divider are unchanged; Details' own menus, tooltips and segment controls work as before.

**Compatibility**
- Retail / Midnight 12.1.5.
- WoW Forever 1.60.1: the same package installs; the chat and Details layout there is unchanged from 1.5.2.
- `/banzai header` reports the header fonts, sizes, opacities and content gutters (read only).

## 1.5.2 - Unit frames

**Unit frames ([APPEARANCE.md](APPEARANCE.md))**
- Extended BANZAI Weave across supported Party, Raid, Boss and Arena health frames.
- Active health retains semantic / class colouring through the BANZAI Weave texture.
- Depleted health uses the matching dark textured surface.
- BANZAI Smooth remains selectable globally (BANZAI > APPEARANCE > BAR TEXTURE).

**Arena ([PVP.md](PVP.md))**
- Removed duplicate enemy Arena-frame presentation.
- BANZAI now keeps one authoritative Arena-frame system where supported.
- Retained Arena frames use compact BANZAI styling and BANZAI Weave.
- Existing cast, trinket, CC, defensive, target and focus information remains available where supported.
- `/banzai arena` and `/banzai frames` report the arena frame systems and the bar texture on each kind of unit frame.

**Compatibility**
- Retail / Midnight 12.1.5.
- WoW Forever 1.60.1.
- No sArena Reloaded dependency.

## 1.5.1 - BANZAI Weave

**Bar textures ([APPEARANCE.md](APPEARANCE.md))**
- Added BANZAI Weave, a new BANZAI-owned status-bar texture with irregular diagonal slash detail.
- BANZAI Weave is now the default bar texture.
- Depleted health, resource and supported status bars retain a darker version of the same textured material instead of becoming a flat trough.
- Active bar regions preserve their normal semantic colours.
- BANZAI Smooth remains available as an alternative (BANZAI > APPEARANCE > BAR TEXTURE, or `/banzai bars smooth|weave`).

**Compatibility**
- BANZAI Weave is validated on Retail / Midnight 12.1.5 and WoW Forever 1.60.1.
- Existing BANZAI geometry, materials and window skins remain unchanged.

## 1.5.0 - WoW Forever

One BANZAI UI for Retail 12.1.5 and WoW Forever 1.60.1. On Retail nothing changes beyond the version.

**WoW Forever**
- Added WoW Forever 1.60.1 support ([WOW-FOREVER.md](WOW-FOREVER.md)).
- Added Forever-aware ElvUI profile adaptation.
- Added Forever talent-tree handling (the leading tree is shown as the spec).
- Added flavor-aware Character Sync: a configuration from one client is never written into the other.
- Added Forever-aware cooldown and PvP capability handling - what the client has no data for is left out.
- Added Restore Pre-Banzai support for Forever and the prerequisite check `/banzai forever`.

**Window Skins (WoW Forever, [WINDOW-SKINS.md](WINDOW-SKINS.md))**
- Fixed the Forever Chat tab / layout interaction.
- Added optional BANZAI skins for supported Blizzard windows.
- Added optional Zygor skin integration.
- Added optional Baganator skin integration.
- Added independent Window Skin toggles.

**Compatibility**
- Preserved Retail support.
- Preserved BanzaiSland integration.
- BANZAI Default remains Shojumaru at 105 %.

**Known / deferred validation**
- Dedicated healer-role live validation deferred (automatic healer-role adaptation is implemented for Forever but has not yet completed dedicated live healer validation).
- Dedicated PvP / Arena / Battleground live validation deferred.
- Own cooldown bars show nothing on Forever yet (no verified spell list).

## 1.4.0 - first public release

Based on the 1.3.8 line. Release engineering and the final display-font set; no new features.

- **Display fonts**: the full selector - Automatic, BANZAI Default, Shojumaru, Ryujin Attack, Gang of Three, Osaka Sans, Sekaiwo, Xangda Shiny, Ninja Naruto, Information Font. **BANZAI Default is Shojumaru at 105 %**; Automatic uses it only for fully supported strings and the Information Font otherwise; an alternate is drawn at its own size with whole-string fallback.
- **Notices and provenance**: every shipped font file is listed with author, source, licence basis and SHA-256 in `media\fonts\FONT-NOTICES.txt`; the supplied licence / readme texts ship beside the fonts. Faces that were evaluated but not cleared for distribution are not shipped; an old selection of one becomes BANZAI Default.
- **No auto-apply on first login**: BANZAI waits until you press **Apply / repair Banzai** on HOME (or APPLY BANZAI under CHARACTER SYNC).
- Player documentation (this folder).

## Earlier milestones (1.3.x)

- **1.3.8** - launcher-host compatibility: BANZAI UI's small top-centre wordmark steps aside while BanzaiSland hosts the integrated BANZAI SLAND launcher; the saved logo setting is never changed.
- **1.3.7** - HARDKORH PARCHMENT material corrected: tiled at a fixed grain, never stretched.
- **1.3.6** - a real centre gutter between the Details DAMAGE and HEALING meters.
- **1.3.5** - runtime cleanup: stray lines traced and removed; BANZAI's own PvP visuals cleaned up; a Details divider.
- **1.3.4** - PvP frames made fully hands-off; a lower bamboo cast bar in BANZAI SPLIT.
- **1.3.3** - PvP frame safety, a synthetic TARGET NPC preview, the BANZAI SPLIT identity circle and the bamboo cast bar.
- **1.3.2** - Darren's original BANZAI class identities (13 classes) with the **Identity art** choice.
- **1.3.1** - BANZAI SPLIT runtime corrections, the **Bar thickness** setting, tracker ownership.
- **1.3.0** - the optional **BANZAI SPLIT** unit frames, split party frames and **BANZAI COMPACT** Details rows; BANZAI CLASSIC unchanged and still the default.

## Before 1.3

- **1.2.x** - gameplay polish: Banzai Square / Circles action buttons, chat flush with the left edge, the BUFFS panel.
- **1.1.x** - the panel material (border style and background) for chat, Details and minimap; parchment readability.
- **1.0.x** - unit frames, the BANZAI settings pages, AFK screen, tooltips, Character Sync, objective tracker ownership.
