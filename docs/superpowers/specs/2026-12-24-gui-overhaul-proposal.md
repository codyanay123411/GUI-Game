# One frame for the whole match

Status: **two parts wanted, the rest dropped (Cody, 2026-12-24): "I only want the news line and the 'answer now' spot, not the full frame." Not to be started:** it waits with the interface polish until he says go, and the list of center-screen pop-ups comes first. The pictures are drawings over real pictures of the game; names and numbers are made up.

## The idea

Today every part of the interface floats over the map and picks its own spot, so parts land on each other. Here the screen is split into **fixed places**. Each kind of thing has one place, and the map gets the rest. Nothing can cover anything, because no two things share a place.

| Place | What goes there |
| --- | --- |
| Top line | Land to win, time, gold, Prestige, troops |
| News line | Every notice, one at a time, newest first. Press **Earlier** for the rest |
| Left | The menu |
| Right, top | What needs an answer now: attacks, then offers, with their seconds |
| Right, middle | What you selected, or the tab you opened |
| Right, bottom | Your ruler and your army, then the corner map |
| Middle | The map. Only things standing on the land are drawn there |

## Computer: today and proposed

![Today, and two moments of the proposal](images/2026-12-24-gui-computer.jpg)

## Phone: today and proposed

![Two moments today, beside the proposal](images/2026-12-24-gui-phone.jpg)

With nothing selected the right side closes and the map is wide:

![Phone, nothing selected](images/2026-12-24-gui-phone-quiet.jpg)

Opening Menu fills the right side with the same buttons as today, so the corner map no longer has to hide. Tapping your own card finds you. Recenter sits on the corner map.

## What gets better

| Today | Proposed |
| --- | --- |
| A notice covers the map key, or the open menu | It has its own line |
| Several notices replace each other and are lost | Earlier keeps them |
| On a phone "+40/min" runs into "Prestige", and "+800 away" runs off the end | Rates are in Economy, so the numbers fit |
| The province menu covers the land you are looking at | It is beside the map |
| "Match ended" sits on the victory card | It goes on the news line |
| The attack, the offer and the province panel compete for one spot | They stack: attack, offer, then the rest |
| Your army's line and the corner map have to dodge each other | They have fixed places, one above the other |

**The map key** goes behind a small button on the corner map.

## Later features have a place already

![War room, visiting, captured rulers and fog](images/2026-12-24-gui-later.jpg)

- **War room:** the same frame. The room is in the middle, chat and Start on the right.
- **Visiting a province:** the 3D place takes the middle. The corner map stays, which is what you described for phones.
- **Captured rulers:** one card on the right, with its choices.
- **Fog of war:** the middle and the corner map only. [Design](2026-12-24-fog-of-war-design.md).

## What gets worse

- **The map is boxed in.** On a computer it shows about as much clear land as today, because so much of today's map is covered. **On a phone it shows about a fifth less with nothing open, and about a third less with a province open.** These are estimates from the pictures.
- The province menu is no longer next to the province, so your eye travels farther.
- It is a big job. Every screen moves, and every one must be checked on a computer, a phone and at the largest text.

**A smaller version:** only the news line and the "answer now" spot. That fixes most of the overlaps and leaves the rest as it is. If you want one thing from this page, the agent suggests that one.

## Where this meets your rules

1. **The province menu** follows its province on the map today. Here it doesn't. Is that all right?
2. **Pop-ups.** You asked to first see every center-screen pop-up side by side, and to change nothing until you approve one style. That still comes first if you use any of this.
3. **Gold means you can do it now.** Kept. Info turns slate here, because it is a secondary button.
4. **The corner map** stays where you put it: bottom right on a computer, under Menu on a phone.

## If you like it

One place at a time, each shown to you: the news line, "answer now", the right side, the phone, then the rest. The corner map's place is already one setting.
