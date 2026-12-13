# FAQ

**What is BANZAI UI?**
A complete ElvUI-based look: bamboo panels, a green -> emerald -> violet -> purple identity gradient, two frame styles (BANZAI CLASSIC and BANZAI SPLIT), three panel materials, Darren's original class identity artwork, a Banzai objective tracker, cast history, AFK screen, and Character Sync to carry one setup to your other characters.

**What do I need?**
ElvUI and JiberishMedia (both installed separately; JiberishMedia has its own licence and is not in the zip). Details!, mMediaTag, Eltruism, JiberishIcons, Kaliel's Tracker and MinimapButtonButton are optional and used when present.

**Nothing happened after I logged in.**
From 1.6.0 BANZAI sets itself up at a character's first login. Check `/banzai status` for these cases: the automatic setup is off (`/banzai autoapply on`); the character was restored (it stays off until **Apply / repair Banzai** on HOME); you were in combat (BANZAI waits until combat ends); or another UI that BANZAI does not run beside is loaded (BANZAI says so in chat and on HOME).

**Will it overwrite my ElvUI profile?**
BANZAI writes its own ElvUI profile and records the profile you were using first. **BACKUP & RESTORE > Restore pre-Banzai settings** switches back.

**Does it touch my spells, bars, macros or keybinds?**
No. Not on apply, not on sync, not on restore. Only visual settings are written.

**Which is the default frame style?**
BANZAI CLASSIC. BANZAI SPLIT is a per-character choice under UNIT FRAMES > FRAME STYLE.

**What is the default font?**
BANZAI Default = Shojumaru at 105 %. Automatic uses it for fully supported strings and the Information Font otherwise. Seven display faces and the Information Font are selectable. [FONTS.md](FONTS.md)

**Why is a heading suddenly in the small font?**
The chosen display face cannot show one of its characters (Xangda Shiny, for example, has letters only), so the whole string is drawn in the Information Font. That is the rule, not a bug.

**Can my characters have different looks?**
Yes. Frame style, identity art and the split positions are per character. Character Sync only moves what you ask it to, on the character you press the button on.

**Does Character Sync copy my whole saved-variables file?**
No. It carries the list under CHARACTER SYNC > WHAT SYNCS and nothing else; gameplay data is never copied.

**I use Kaliel's Tracker.**
With the Banzai tracker on, Kaliel's is hidden through its own visibility setting and restored when you turn the Banzai tracker off. Its files are not touched.

**Is BanzaiSland required?**
It is included: from 1.6.0 the BANZAI UI zip has a `BanzaiSland` folder (BanzaiSland 1.1.0). With it enabled the integrated BANZAI SLAND launcher opens either addon's settings and BANZAI UI's small wordmark steps aside; without it BANZAI UI works and its own wordmark opens the settings. If you also had the standalone BanzaiSland from CurseForge / WowUp, you can remove that entry - your settings are kept. If BanzaiSland goes missing after that, update or reinstall BANZAI UI. `/banzai status` shows the BanzaiSland line.

**Does it work on WoW Forever?**
Yes, from 1.5.0: the same package installs on Retail 12.1.5 and on WoW Forever 1.60.1. See [WOW-FOREVER.md](WOW-FOREVER.md) for what is adapted there and what is still to be validated in live play (the healer layout, PvP).

**Is this JiberishUI?**
BANZAI UI grew out of a private restoration of the JiberishUI Shinto/Bushido look and is published with the permission Darren established with its original author. The original author does not endorse, support or maintain BANZAI UI; please do not contact JiberishUI about it.

**Where do I report a problem?**
[SUPPORT.md](SUPPORT.md).
