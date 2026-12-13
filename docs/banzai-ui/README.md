# BANZAI UI

**Version 1.6.0** - World of Warcraft Retail 12.1.7 and 12.1.5 (Interface 120107, 120105) and WoW Forever 1.60.1 (Interface 16001). BanzaiSland is included as its own folder. One package for both clients; WoW Forever specifics: [WOW-FOREVER.md](WOW-FOREVER.md).

BANZAI UI is a complete ElvUI-based look for World of Warcraft: a bamboo construction around chat, meters, minimap and buffs, a green -> emerald -> violet -> purple identity gradient on every frame, and Darren's original class identity artwork for all thirteen classes. It installs as two addons:

| Folder | Shown in the AddOns list as | Does |
|---|---|---|
| `BushidoPrivateRestore` | **Banzai** | the ElvUI / Details profile layer, the BANZAI settings pages, Character Sync, Backup & Restore |
| `BushidoPrivateCompat` | **Banzai Art** | everything drawn: bamboo panels, class circles, BANZAI SPLIT frames, cast history, objective tracker, AFK screen, fonts |

## Requirements

- **ElvUI** - required.
- **JiberishMedia** - required. Separate download under its own licence; it is **not** included in this zip.
- Included: BanzaiSland (its own folder in the zip). Optional (used when installed, never required): Details!, ElvUI_mMediaTag + !mMT_MediaPack, ElvUI_EltreumUI (Eltruism), JiberishIcons, !KalielsTracker, MinimapButtonButton; on WoW Forever also Zygor Guides Viewer and Baganator for their optional [window skins](WINDOW-SKINS.md).

## Install

1. Close World of Warcraft.
2. Extract the zip into `World of Warcraft\_retail_\Interface\AddOns\` (Retail) or `World of Warcraft\_forever_\Interface\AddOns\` (WoW Forever) - you get `BushidoPrivateCompat` and `BushidoPrivateRestore`.
3. Install ElvUI and JiberishMedia separately if you do not have them.
4. Start the game and make sure **Banzai**, **Banzai Art**, **ElvUI** and **JiberishMedia** are ticked in the AddOns list.
5. Log in. Details: [INSTALLATION.md](INSTALLATION.md).

## First steps

From 1.6.0 BANZAI sets itself up once on every character that has it enabled. Your current ElvUI, Details and tracker setup is saved first.

1. Log in. BANZAI applies itself (out of combat) and asks one question: **Reload now**. It asks this only once per character. Later logins find BANZAI in place.
2. Prefer to do it by hand? Type `/banzai autoapply off` (or untick **Set BANZAI up by itself on every character** on **HOME**), then press **Apply / repair Banzai** on **HOME** when you are ready.
3. A character you put back with **Restore pre-Banzai settings** stays as it is until you apply BANZAI on it again.
4. Reload when asked. Everything after that applies immediately except a few settings whose description says *A reload applies it*.
5. `/banzai status` prints the version and the current state in chat.

To go back at any time: **BACKUP & RESTORE** > **Restore pre-Banzai settings**, or `/banzai restore`. See [RESTORE-PRE-BANZAI.md](RESTORE-PRE-BANZAI.md).

## Guides

| Start | Look | Frames and combat | Screen | More |
|---|---|---|---|---|
| [Installation](INSTALLATION.md) | [Appearance](APPEARANCE.md) | [BANZAI CLASSIC](CLASSIC.md) | [Chat](CHAT.md) | [Character Sync](CHARACTER-SYNC.md) |
| [Getting started](GETTING-STARTED.md) | [Materials](MATERIALS.md) | [BANZAI SPLIT](SPLIT.md) | [Details](DETAILS.md) | [Master Character](MASTER-CHARACTER.md) |
| [FAQ](FAQ.md) | [Fonts](FONTS.md) | [PvP](PVP.md) | [Buffs](BUFFS.md) | [Restore Pre-Banzai](RESTORE-PRE-BANZAI.md) |
| [Troubleshooting](TROUBLESHOOTING.md) | [AFK screen](AFK.md) | [Action bars](ACTION-BARS.md) | [Objectives](OBJECTIVES.md) | [Changelog](CHANGELOG.md) |
| [Support](SUPPORT.md) | [Window skins](WINDOW-SKINS.md) | [Cast history](CAST-HISTORY.md) | [Minimap](MINIMAP.md) | [Credits](CREDITS.md) |
| [WoW Forever](WOW-FOREVER.md) | | | | |

## Where it comes from

BANZAI UI grew out of a private restoration of the JiberishUI Shinto/Bushido look and is published with the permission Darren established with its original author. The original author does not endorse, support or maintain BANZAI UI; please do not contact JiberishUI about it.

## Licence and notices

BANZAI UI's own code, bamboo art, wordmark and class identity artwork are by Darren (HARDKORH). The display fonts shipped in `BushidoPrivateCompat\media\fonts\` belong to their authors and are listed with source, licence basis and checksum in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) and in `media\fonts\FONT-NOTICES.txt` inside the addon. ElvUI, JiberishMedia and the optional addons are separate projects under their own licences and are not included.

World of Warcraft and Blizzard Entertainment are trademarks or registered trademarks of Blizzard Entertainment, Inc. BANZAI UI is not affiliated with or endorsed by Blizzard Entertainment.
