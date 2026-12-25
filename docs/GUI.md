# GUI

Rules for building and changing the game's interface. The code is the final word on names and numbers; the full dated record is in [the archived presentation report](archive/2026-12/GAME_PRESENTATION_SETTINGS.md).

The page instances (`HierarchyPrototypeGui`) live in Studio, not in Git. Controllers in `StarterPlayerScripts/Controllers` lay them out and fill them. Inspect the live interface before changing it.

## The idea: touch the thing

Every action is about **land, a person, or you**, so there is no menu. You touch the thing you want to do something with, and only what works now shows up. [Cody's words, and where everything went](superpowers/specs/2026-12-25-touch-the-thing-gui.md).

**A future feature must fit land, people, you, or an alert. Otherwise it doesn't get a button.**

- **As little on screen as possible.** In a match: one line (gold, troops, time, land), People, Chat and your crest. Before adding any button, check if it is really needed.
- **Land:** a card with at most three actions. The land stays visible above it. Its name opens the details.
- **A person:** one card, reached from their land, their badge, the People list or chat.
- **You:** the crest. Title, Find me, Settings, Leave.
- **An alert:** everything waiting for an answer goes through `MatchAnswers`, most urgent first, with a count. Nothing runs out without a Missed line.
- **A short message** goes through `MatchNews`, never your own box.
- **Fog.** A screen may only show what the server sent. Land, a person or defenders nobody told us about say "Unknown" or "Out of sight", never a guess and never a blank. Land rows have `hidden`, people have `unknown`.
- Dragging is never the only way: tapping the land and pressing the button does the same.
- The switch for the old corner map is the Workspace attribute `CornerMap`.

**Typing with an on-screen keyboard** (phone, tablet or touch computer): the typing box and any attack stay above the keyboard, on every screen. Use `Device.KeyboardTop()`. In Studio the Workspace attribute `TestKeyboard` (pixels) pretends one is open.

## One game on every device

**The phone is the starting point.** Design every screen for a phone first.

- **Tablet:** what the phone has, with more room.
- **Computer:** the same design, then what makes sense for a mouse, a keyboard and a big screen.

**Go by what the player is really using, not only the device card.** Ask one of these, never "is this a phone": `Device.UsesTouch()` (fingers right now), `Device.IsSmall()` (room for one thing at a time), `Device.KeyboardTop()` (an on-screen keyboard is up). A tablet with a mouse and keys counts as a computer while they are used. Only the sound still asks `IsPhone()`. [Ruling](log/DECISIONS.md#2026-12-25--one-gui-on-every-device-a-better-ship-and-capital-and-all-of-fog-of-war).

**The only differences, and why:**

| What | Fingers or a small screen | Mouse and keys, or a big screen | Why |
| --- | --- | --- | --- |
| Keys, and the key shown on a button | None | Tab, C, R, F, G, V, 1 to 9 | There is a keyboard |
| Button height | At least 40 | 34 | A finger is wider than a mouse |
| The small x in Members | Hidden; type `;unrole` | Shown | Easy to hit by accident with a finger |
| Kohl's buttons, report buttons | 40 tall | As Kohl made them | Same |
| Grabbing your ruler, touching a badge | Wider area | Tighter | Same |
| An attack while a page is open | One line on a small screen | A card beside the page | A small screen has no room beside a page |
| Line and card widths, short words ("1/23") | Small screen | "1 of 23 land" | Room |
| Replay | Tabs on a small screen | Side by side | Room |
| Room buttons while a page is open | Hidden on a small screen | Stay | Room |
| Typing with an on-screen keyboard | Only the line you type and any attack stay when little room is left | The same if a touch computer has one | The keyboard covers half the screen |
| Detailed soldiers | Only the nearest | More | Speed |
| The weak-phone map | When the device draws too short, or a touch device can't tell | When the device draws too short | Speed |
| Your battles heard from far away | Only near ones | All yours | A small speaker; the Director kept this as it is |

- **The admin command bar** takes the whole top row, so on every device the line, People, Chat, You and the news line hide while it is open, and are back the moment it closes. An attack or offer then takes the top row in one line, and the bar and its suggestions move down under it.
- **The admin panel** fills a small screen, so ours hides there too. On a tablet or computer it is a window with room around it: ours stays, under the panel, never over it. An attack or offer takes the top row in one line. A news line the panel covers waits until it can be read.
- **The answer to an admin command** closes the panel first, on every device.

## The look

A medieval war table, not a website: dark wood pages, parchment buttons, gold for the main thing, thin borders, icons drawn with lines (`ScreenIcons`, no uploads). One visual language everywhere; no second GUI framework and no copied colour values.

- Gold (`action`): the main thing to do here, and it works now. Also the current pick.
- Parchment (`slate`, with `ink` words): everything else that works now.
- Dark (`disabled`): won't work now; say why in a few words.
- Red (`danger`): destructive or hostile: Betray, Break, errors, attacks.
- Bright gold (`accentGold`): emphasis, not a button: alerts' borders, finished progress, selection, your own ring, victory.

**Text is short and glanceable.** One fact per line, no paragraphs. A button is an icon and a short word. The choice and its button come first, the facts under them. Costs and results that cannot be undone stay visible. What can't be taken back asks twice. AI rulers' names end in "(AI)".

**Purposeful exceptions to the theme** (keep them; add new ones to this list): realm and ruler colours on the map and crests, the near-white region outline, gold selection, red hostile/error states, province name plates on the 3D map (`panel` at 0.3 transparency), modal scrims, round badges, the corner map (realm colours, sea and a white outline), and native Roblox and Kohl chrome.

## Theme tokens and helpers

`ReplicatedStorage/Shared/Util/PrototypeGuiTheme.luau` is the only source of colours and component styles.

Colour tokens (`Theme.Colors`):

| Token | Use |
| --- | --- |
| `panel`, `well`, `row` | Dark wood page; inset areas and inputs; list rows |
| `slate`, `ink` | Parchment buttons; the words and icons on them |
| `stroke`, `scrollBar` | Borders; scrollbars |
| `mapStage` | Behind the map |
| `overlay`, `toast`, `toastError` | Urgent offers; notices; error notices |
| `textPrimary`, `textSecondary`, `textMuted` | Headings and values; body; captions and placeholders |
| `section` | Section names |
| `action`, `actionText` | Gold buttons |
| `accentGold` | Emphasis (see above) |
| `danger`, `dangerText` | Red buttons and alerts |
| `disabled`, `disabledText` | Dark buttons and locked inputs |

Helpers:

| Helper | For |
| --- | --- |
| `applyPanel(panel, urgent?)` | Panel surface, corner and border; `urgent` gives the gold-bordered offer style |
| `applyPrimaryButton(button, enabled)` | Gold when enabled, dark when not |
| `applySecondaryButton(button, enabled)` | Parchment button |
| `applyDangerButton(button)` | Red; reads `button.Active` |
| `applyInput(textBox)`, `applyInputState(textBox)` | Text boxes; the second repaints after `TextEditable` changes |
| `applyScroll(scroll)` | Scrolling area and its bar |
| `applyText(label, role)` | `"Heading"` (16 bold), `"Body"` (14), `"Caption"` (12) |
| `applyToast(toast, kind)` | Notices |
| `AppliedTextSize(base)` | The final size after settings; measure text with this |
| `PanelTransparency(base)` | Transparency after Panel Opacity |
| `PresentationChanged` | Fires when settings change; re-run your layout |

How styling reaches a control:

- Each helper sets a `ThemeRole` attribute. `GameSettingsController` watches every descendant of the screen, calls `StyleControl`, records the authored font, size, corner, padding and transparency, then applies the current settings. Runtime-created controls are picked up automatically; a GUI outside the main screen registers with `GameSettingsController.RegisterPresentationRoot`.
- Never write an applied font or size back as a base value, and never scale templates (anything under `Templates` is skipped; clones are styled when used).
- `ThemeRole` is about looks only, never permission. The caller owns `Active`, validation and input flags.
- Buttons named `CancelButton`, `BackButton`, `Close`, `CloseButton`, `HelpButton`, `DirectButton` or `Continue` are always restyled as secondary.
- Rows that own their colours (conversation rows, relation rows) clear `ThemeRole` so the theme leaves them alone.
- Set the `SemanticColor` attribute **before parenting** anything whose colour carries meaning (key chips, progress bars, scrims). Settings then skip it, so Panel Opacity cannot fade it.
- Reuse buttons and rows while the same content refreshes. Destroying and rebuilding them on each update can swallow a click.

## Shared widgets

`StarterPlayerScripts/Controllers/PanelWidgets.luau`. Presentation only: pass values the server already sent.

| Widget | What it is |
| --- | --- |
| `Content(panel)` | The scrolling body under a panel's header |
| `Stack` | A group of rows sharing one place in the order |
| `Section` | Section name |
| `Line` | Label left, value right; with no value the label takes the full width |
| `Big`, `Note` | A large value; a short caption line |
| `Progress` | Line plus bar plus optional note; finished bars turn `accentGold`, unfinished use `action` |
| `Choices` | A row of choices; gold is the pick, dark can't be picked |
| `ActionRow` | Name, optional detail line, optional button; `card` gives it its own surface |
| `Ladder` | Equal steps with the current one highlighted |
| `Number(value)` | Thousands separators, at most two decimals |

Other shared pieces:

- `ScreenCard`: the one small card at the bottom of the map. Land, people and your army all use it.
- `ScreenLook`: buttons with an icon, panels, the line. `ScreenPlaces`: where everything goes, from the screen's size. `ScreenCheck`: finds anything covered, cut off or too small to press; every screen must pass it on the smallest phone at the largest text.
- `CommitmentBar`: the troop slider. Battles use six stops ending at 100%, recruiting and lords use five.
- `ContextTransitions`: opens and closes pages and sets their input flags.
- `ChatIdentity`: formats speakers for Chat and admin Logs. Don't colour names by hand. Ruler colours come from `RealmColors.Readable`; badges from `CommunicationsConfig.Badges`. Player text goes through `ChatIdentity.Typed` and `Safe` before rich text.
- `ContextActionResolver.CardActions` decides which buttons a land's card has; `PersonCard` decides a person's.

## Layout

`ScreenPlaces` places what is always on screen, the card and the alerts. `DeviceController` decides the layout. **A page takes its place from `DeviceController.Drawer(gui)`**; don't compute your own.

The player picks Phone, Tablet or Computer on a card shown once; Settings under the crest reopens it. The card is a hint: a small screen or real fingers count whatever was picked. Mouse, keyboard and fingers always work.

- The line is at the top left, beside Roblox's button; People, Chat and the crest are at the top right, on the map, in rooms and while walking. They never sit under the thumbstick or a thumb.
- The news line is under the line. A page opens on the right, under the three buttons. A card is at the bottom middle.
- **Small screen:** alerts are one line across the top while anything is open; "+2" opens the rest. **Tablet and computer:** alerts are cards at the top right, and one line while the command bar or admin panel is open.
- **Rooms:** one line and at most two buttons at the foot. A button for a thing appears when you stand next to it.
- **Lobby:** one page on the left, the map beside it; only the crest is at the top.
- `MoveNotice` covers the whole screen during a server move and shows OK only if the move failed.
- Leaving a match and removing someone take two presses. After a match, Lobby takes one.

**Always:** measure text at its applied size, reflow long text, and make every control reachable by scrolling. Hide a section that has nothing to say.

## Player settings

Defined in `ReplicatedStorage/Shared/Config/GameSettingsConfig.luau`. They are server-wide and runtime-only: `GameSettingsService` holds them, only the game creator may change them (checked on the server for every request), game testers may view, and a new server starts from defaults. The controls appear as GAME UI and GAME AUDIO in the admin Settings window.

| Key | Default | Range |
| --- | --- | --- |
| `Font` | GothamSSm | GothamSSm, SourceSansPro, Roboto, Arial |
| `FontScale` | 1 | 0.9–1.1 |
| `UIScale` | 1 | 0.9–1.1 |
| `CornerRadius` | 8 | 0–16 |
| `Padding` | 10 | 6–12 |
| `BackgroundStrength` | 1 | 0.85–1 |
| `PanelOpacity` | 1 | 0.8–1 |
| `AnimationSpeed` | 1 | 0.5–2 |
| `ProvinceLabelsEnabled` | on | on/off |
| `AnimationsEnabled` | on | on/off |
| `MasterUIVolume` | 0.5 | 0–1 |
| `InterfaceSoundsEnabled` | on | on/off |
| `HoverSoundsEnabled` | off | on/off (no longer used: there is no hover sound) |
| `NotificationSoundsEnabled` | on | on/off (also gates the refusal knock) |
| `InteractionVolume`, `NotificationVolume`, `ErrorVolume` | 0.6 | 0–1 (no longer used; the player's sliders replaced them) |

- Text size is base × `FontScale` × `UIScale`, kept between 10 and 42. `UIScale` changes text, navigation, panel and row density; it does not zoom the whole screen. Multiply your own pixel sizes by `Theme.Presentation.UIScale`.
- Fonts keep their authored weight and style. GothamSSm means `rbxasset://fonts/families/GothamSSm.json`; never swap the default family.
- Round shapes use scale-based corners and keep them.
- With animations off, everything jumps to its final state; nothing may depend on a tween finishing.

**Every GUI change is checked at the largest text and scale (`FontScale` 1.1, `UIScale` 1.1) and at `PanelOpacity` 0.8**, and in all four fonts when text was added or resized.

## Input

- The map ignores a pointer that is over a panel. A panel, button or marker placed over the map sets the `BlocksMapInput` attribute so a press on it never selects land underneath. Labels and decoration stay passive (`Active = false`) so drags and zoom pass through.
- `ContextTransitions.Show` sets `BlocksMapInput` and `Active` for context panels and clears them the moment a panel closes, before any fade ends. A panel that wants clicks to pass through its background sets `MapInputThroughBackground = true` first; none does today.
- The map answers first to a badge under the finger, then to land. Dragging from your own badge drags your ruler; anywhere else it moves the map.
- One x, always in the same corner, closes whatever is open; so do X and Esc.
- **Keys** (computer only, shown small on the button): Tab People, C Chat, R You, F and G answer an alert, 1 to 9 press a card's buttons, V finds you, E the button in a room, WASD, Q and E move the map. Typing in a box suppresses them. Roblox's own player list is hidden.
- Touch: tap to select, drag to move, pinch to zoom, twist to turn the 3D map. Touch has no hover, so nothing may be reachable only by hovering. Targets are 40 px high whenever touch is in use.
- 3D camera keys go through `InputContext` and `InputAction` objects in `MapLandCamera`; add bindings there instead of reading keys directly.
- A transition never delays a request to the server. The server decides every action; buttons only ask.
- Ordinary UI shows only what the player may know. No client remotes for admin changes.

## Admin and Kohl windows

- Admin, moderation and report windows are Kohl windows built by **project addons only** (`GamePresentationKohlClient`, `AdminKohlThemeClient`, `ModerationKohlAddon`, `CurrentServerKohlClient`). Never edit or fork Kohl's own source.
- They use Kohl's components and theme, not game gold buttons. Don't recolour them from the game theme.
- The project default look is `ReplicatedStorage/Shared/Util/KohlPrototypeTheme.luau` (window `Transparency` 0.04; it must stay above 0 because some Kohl dropdowns check for that). Store base values only; Kohl derives the rest.
- A control's default property can be Kohl's shared theme state. Never set it through the control (`button.BackgroundTransparency(value)`): that restyles every Kohl control. Pass the control its own value when creating it.
- The game never writes Kohl's saved personal settings, and game settings never change a player's Kohl theme.
- Settings → Export Appearance shows the current resolved Kohl theme as JSON to copy (`KohlAppearanceExport.luau`). It saves and sends nothing. Use it to capture a look before changing the default.
- The addons rely on a few internal Kohl handles, guarded in code. Recheck them after a Kohl update.
- The report form and admin Players page share the This server / All players buttons (`scopeTabs` in `ModerationController`).

## Audio

Every sound goes through `ReplicatedStorage/Shared/Util/GameSounds.luau`; what each event plays is in `Shared/Config/SoundCatalog.luau`. `GameSettingsController` still wires the interface centrally: buttons click, panels named `…Panel` open and close, selecting a province plays Select. `SoundController` plays the game's events from the state the screens read. Don't add per-button sound code; call `GameSounds.Play(name)` only for something neither can see. There is no hover sound. Each player's Music, Effects and Interface sliders are on the Device card when it is opened from the menu.

## Before you call a GUI change done

1. Inspected the live interface first, and reused the theme helpers and widgets.
2. Checked it in Play beside existing screens, at a wide window (about 1460) and a narrow one (about 960).
3. Checked at 1.1 text, 1.1 UI scale and 0.8 opacity; four fonts if text changed.
4. Checked on the simulator: the smallest phone (iPhone 7) at the largest text first, then a tablet (iPad).
5. Reopened it, and checked generated rows, empty, disabled and error states.
6. No clipped text; every control reachable; nothing over the map swallows or leaks clicks.
7. Text is short: one fact per line, gold only for the main thing that works now.
8. Counted the taps for the action, and asked whether a new player would know what to touch.
9. Said plainly what was seen in Play and what was not tested. Compiling is not a visual check.
