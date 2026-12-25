# GUI

Rules for building and changing the game's interface. The code is the final word on names and numbers; the full dated record is in [the archived presentation report](archive/2026-12/GAME_PRESENTATION_SETTINGS.md).

GUI instances (`HierarchyPrototypeGui` and its panels) live in Studio, not in Git. Controllers in `StarterPlayerScripts/Controllers` lay them out and fill them. Inspect the live interface before changing it.

## The new GUI

Being built from the [approved design](superpowers/specs/2026-12-24-phone-first-gui-design.md), one step at a time. Until a step is accepted, the rest of this page describes the live screens. New screens take their place from `ScreenPlaces`, their pieces from `ScreenLook`, and must pass `ScreenCheck` on the smallest phone at the largest text. **Steps 2 and 3 are real screens** behind the Workspace attribute `NewScreens` (`;newscreens`), off by default: `MatchScreen`, `MatchAnswers`, `MatchNews`. Keep both sets working until Cody accepts the new one. Send a short message with `MatchNews`, never your own box. Anything needing an answer goes through `MatchAnswers`.

**Typing on a phone:** the typing box and any attack stay above the phone's keyboard, on every screen. Use `Device.KeyboardTop()`. In Studio the Workspace attribute `TestKeyboard` (a number of pixels) pretends one is open.

Extra colours in `ScreenLook` are `slate` (buttons on panels), `attackText`, `attackEdge`, `prestige` and `troops`.

## The look

Slate panels, warm text, gold actions, red for destructive actions, thin borders, small corners. One visual language everywhere; no second GUI framework and no copied colour values.

**Gold means you can do it now. Dark means you can't.** This is the Director's rule and applies to every button and choice:

- Gold (`action`): pressing it works right now, from where you are. Also the current pick in a row of choices, and Start/Ready.
- Dark (`disabled`): it won't work now. A dark button that still opens a panel explaining why stays pressable (see the province menu below).
- Slate (`well`): secondary. Back, Cancel, Close, Help, navigation, the choices not picked.
- Red (`danger`): destructive or hostile: Betray, Break, errors, failed attacks, unread alert.
- Bright gold (`accentGold`): emphasis, not a button: urgent offer borders, finished progress bars, selection on the map, your own crest ring, victory.

**Text is short and glanceable.**

- One fact per line. No paragraphs in game menus.
- A button says what it does and its amount.
- Costs, locks and results that cannot be undone always stay visible.
- Facts are label-and-value rows; a sentence takes the whole width.
- Use `Resolver.ShortRelation` and `Resolver.PlainReason` for relation and refusal wording. AI rulers' names end in "(AI)" on every screen.
- Notices clear themselves after about six seconds.

**Purposeful exceptions to the theme** (keep them; add new ones to this list): realm and ruler colours on the map and crests, the near-white region outline, gold selection, red hostile/error states, province name plates on the 3D map (`panel` at 0.3 transparency), modal scrims, round badges, the corner map (realm colours, sea and a white outline), and native Roblox and Kohl chrome.

## Theme tokens and helpers

`ReplicatedStorage/Shared/Util/PrototypeGuiTheme.luau` is the only source of colours and component styles.

Colour tokens (`Theme.Colors`):

| Token | Use |
| --- | --- |
| `panel`, `well`, `row` | Panel surface; inset areas, inputs, secondary buttons; list rows |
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
| `applySecondaryButton(button, enabled)` | Slate button |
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

- `CommitmentBar`: the troop slider. Any number of evenly spaced stops; battles use six ending at 100%, recruiting and lords use five.
- Offer card and overlay: vassalage, treaty, land offers and council votes share it, one card at a time. A vote puts its time left in the title.
- `AllyHelpNotice`: urgent panel with one gold button and "Not now".
- `ContextTransitions`: opens and closes context panels and sets their input flags.
- `ChatIdentity`: formats speakers for Messages and admin Logs. Don't colour names by hand. Ruler colours come from `RealmColors.Readable`; badges from `CommunicationsConfig.Badges`. Player text goes through `ChatIdentity.Typed` and `Safe` before rich text.
- Build buttons are cards: what pressing does and costs in bold, then what you get.

**Province menu** (`ContextRadialController`): a solid two-column card beside the province that follows zoom and pan and stays inside the map. The main action (`Resolver.MainAction`) is first, Info last. Each action carries `ready`; not-ready buttons are dark, keep `Active`, take the `Unavailable` role, and open a panel that says why. Away from a province, Build, Recruit and Appoint lord still open and offer "Go here".

## Layout

`StrategyPresentationController` places the top bar, navigation, map and side panel. `DeviceController` decides the layout and supplies positions. **New side panels take their place from `DeviceController.Drawer(gui)`** (x, y, width, height); don't compute your own.

The player picks Phone, Tablet or Computer on a card shown once; the Device button reopens it. The choice only changes layout. Mouse, keyboard and fingers work on every layout: use `Device.IsPhone()` for layout and `Device.UsesTouch()` for what the player is holding now.

**Computer and Tablet** (same layout; Tablet and Phone hold the screen in landscape):

- Top bar: 64 px high across the top. Gold, Prestige and Troops each have a column: bold value, secondary-colour rate.
- Navigation rail on the left: 100 px × UI Scale (80 below 760 px wide), buttons 42 px × UI Scale.
- Side panel on the right: 34% of the width × UI Scale, at most 400 px, from y = 76 down. The map takes what is left and reserves the panel's space.
- Players list: below 720 px each row becomes a short card.
- Corner map: bottom right of the map, 240 px. A box placed over the map asks `CornerMap.Avoid` for a free place.
- Map key and province caption sit with the map; the caption adds only what the province menu doesn't show.

**Phone:**

- One 30 px line of numbers at the top (`DeviceController.Bar`), beside Roblox's own buttons when there is room, otherwise on its own row.
- Side panels: 40% of the width × UI Scale, clamped to 240–350 px, nearly full height.
- Map buttons are 40 px high. Menu opens the navigation as a two-column grid.
- Corner map: under Menu, 150 px; hidden while Menu is open.
- The map key shows only while Menu is open. Province text is a thin strip at the bottom, shown only after a selection.
- Notices sit under the map buttons; two offers stand side by side.
- `Device.KeyboardTop()` gives the top of the on-screen keyboard; keep the typing box above it.

**Lobby and waiting room** (the `WaitingRoom` attribute hides the top bar, navigation, key and caption):

- Lobby: one standard panel on the left (42% of the width, 360 to 520 px × UI Scale), map beside it; under 700 px wide the panel takes everything. Play is the tallest button. A full match's Return button is dark.
- Waiting room: panel left, map middle, Messages right. A small screen drops the map and the panel scrolls. Guests, and everyone in a match without a host, see settings as plain lines.
- Screens shorter than 500 px use the hidden top bar's space.
- `MoveNotice` covers the whole screen during a server move and shows OK only if the move failed.
- Leaving a match and removing someone take two presses.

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
- The province menu card blocks map clicks.
- Offers, the Players overview and the match result take precedence over province panels and dismiss them. Empty-map selection closes province panels; Back returns to the province menu. The Map tab closes province panels.
- Hold Tab shows Players; typing in a text box suppresses it. The Players button does the same for anyone without a keyboard. Roblox's own player list is hidden; chat and other Roblox controls are untouched.
- Touch: tap to select, drag to move, pinch to zoom, twist to turn the 3D map. Touch has no hover, so nothing may be reachable only by hovering. Targets are 40 px high on phones and whenever touch is in use.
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
4. Checked on the phone simulator with Phone picked (iPhone 7 is the smallest used).
5. Reopened it, and checked generated rows, empty, disabled and error states.
6. No clipped text; every control reachable; nothing over the map swallows or leaks clicks.
7. Text is short: one fact per line, gold only where it works now.
8. Said plainly what was seen in Play and what was not tested. Compiling is not a visual check.
