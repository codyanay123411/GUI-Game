# Giving land to players

Status: approved by the Director on 2026-12-15. Built the same day; see [Progress](../../archive/2026-12/PROGRESS.md).

## Why

The land limit gives you a reason to hand land out, but only AI lords can take it. The Director wants rulers to hand provinces to the players under them too, and wants a player vassal to be worth more than an AI one.

## Rules

**Ruled earlier**
- Rulers can give provinces to other rulers, including their vassals.
- An AI vassal is worth about a third of a player vassal.

**Proposed: who and what**
- You can offer a province you own to a player who is your direct vassal.
- They have 30 seconds to accept or decline, like a vassalage offer. Nothing changes until they accept.
- You can't offer your Capital, your last province, land under attack or with ships on the way, or land your own ships are still sailing from. Everything is checked again when they accept.
- A province can have one open offer at a time. You can cancel it. It ends by itself if the land changes hands, either of you leaves, they stop being your vassal, or the match ends.

**Proposed: what moves**
- The land, its buildings and any damage. No troops, gold or Prestige you already have.
- From then on it uses their land limit, and its Prestige, army limit and defense are theirs.
- It still counts in full toward your victory and titles, because they're a player in your realm. An AI lord's land counts a third.
- You can't take it back.

**Proposed: what you get**
- Land you gave a player pays you half of the gold it earns, the same as an AI lord. Their other land pays you nothing.
- It pays only while they are your direct vassal and still own it. If they leave, betray you, lose it or give it away, the payments stop for good.
- If it's over their limit, it earns nothing, so it pays you nothing.

## What it does

A plain province over your limit, at 5 gold a minute:

| Choice | Your gold | Counts toward winning |
| --- | ---: | --- |
| Keep it | 0 | In full |
| Give it to an AI lord | 2.5, growing as they build | One third |
| Give it to a player vassal | 2.5, growing if they build | In full |

The player is the better choice, but they can turn on you and keep the land. An AI lord can't.

## What players see

- **Your province:** a "Give land" button when you have a player vassal. It opens a panel where you pick who, with what you give up and what it pays you.
- **The other player:** the usual offer pop-up: "Akuma offers you Riverholt. It earns 14 gold per minute. You pay them half." If they're at their limit, it also says "Over your limit: earns no gold".
- **Economy:** "From your lords" becomes "From your vassals" and includes both. The player paying sees a "Paid to your liege" row.

## Approaches

**Who can receive land**
- **Your own player vassals (chosen):** the land stays in your realm, so nothing about current wars or victory has to change.
- **Anyone:** lets a rival be handed the win, and would cancel battles when land leaves a realm.

**Whether players pay**
- **Half of the land you gave them (chosen):** fair to both sides, and joining someone costs nothing.
- **Nothing:** simpler, but an AI lord would then beat a player on gold.
- **A tax on all their land:** gives players a reason not to become a vassal at all.

## Built for later

- **Betrayal:** a betraying player already leaves your realm, so payments stop without extra rules.
- **Taking land back by paying for it:** the record of who gave each province is what that feature needs.
- **Travel and 3D:** nothing here depends on where a ruler is.

## For the builder

- Share the appointment checks with AI lords instead of copying them. Use one transfer step that doesn't yield.
- Each given province remembers its giver and the ownership revision it was given at, so any later change of owner ends the payments.
- Payments go through the land limit's earnings table, in the same exact units. Payments never pass further up.
- Tell players from AI by the ruler record, never by `userId`.
- Transfers inside a realm must leave wars, fleets, treaties and other offers alone. Test with a battle running elsewhere and one launched from a neighboring province.
- Follow the existing offer pop-up and request-number patterns.

## Not in this version

Giving land to rulers outside your realm, to your liege or to a vassal's vassal; moving AI lords to another player; taking land back; asking for land; changing the share.

## Done when

- Two real players can offer, accept, decline, cancel and let an offer run out.
- Refused cases are tested at both offer and accept.
- Payments match both players' screens, and stop in every case listed above.
- Land, buildings, gold and troops are never lost or copied, including on repeated clicks and restarts.
- Other battles and fleets carry on.
