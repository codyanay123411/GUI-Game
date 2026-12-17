# Creator game presentation settings

Implemented 2026-10-10. AGENT-VERIFIED; Director acceptance remains pending. Presentation/audio only; no gameplay or balance changes and no Roblox publication.

## Installed Kohl inspection and extension

### Project default Kohl appearance — 2026-10-21

The Director-authorized [version 1 preset captured at 20:38:54Z](../docs/verification/kohl-default-appearance-2026-10-21/preset.json) now supplies the admin default for every client, including creator/staff. This supersedes the earlier PrototypeGuiTheme-derived **Kohl** default; the separate gameplay theme remains unchanged. `KohlPrototypeTheme.luau` stores 28 base visual fields plus the inspected writable stock ScrollMidImage state, with exact Font families, content IDs, RGB channels and enums; its previous audio block is unchanged. Installed vendor derivations were inspected: base FontSize 16, Padding 6, CornerRadius 12, Transparency 0.2 and disabled strokes naturally reproduce the remaining 31 exported computed fields. Do not copy derived values into independent UI.Theme states. Background gradient remains disabled and background-image transparency remains 1.

`AdminKohlThemeClient` starts `KohlAppearanceSession` once per Kohl client interface after native Init has consumed the saved profile. The native Default catalogue entry is visual-only; scalar/state in-memory default/saved baselines support existing controls without overwriting durable records. Nested Image dictionaries are not callable theme preference controls. Incoming native Settings deliveries filter visual theme fields before vendor listeners, preserving permission/moderation/audio fields; a delivered Use Saved Settings switch retains its preference effect while restoring current session visuals. Manual session edits and new/reopened windows retain the shared theme; the next fresh session starts from the project preset again. No outbound settings request, DataStore write, vendor Source fork or gameplay recoloring is introduced. Export Appearance remains available.

Compatibility boundary: this addon uses the inspected native Settings `_signal.Fire` dispatch handle and replaces only the single Client-owned Use Saved Settings reload callback in Flux `_connections`, identified by its runtime source. Other listeners remain connected. Recheck these handles/ownership after Kohl auto-updates; guards are not a guarantee against a future behavioral change. This avoids racing deferred Flux bindings and preserves current visuals while nonvisual preferences reload normally. Exact property matching does not prove external asset availability or pixel-perfect font rendering. [Actual checks, screenshots, asset outcomes and remaining limitations](../docs/verification/kohl-default-appearance-2026-10-21.json). Configuration is Director-authorized; agent verification is not Director UX acceptance.

### Export Appearance — 2026-10-21

Kohl **Settings → Export Appearance** snapshots the current resolved client `UI.Theme`, including unsaved appearance previews. The native themed window offers scrollable/selectable JSON, **Select all JSON**, manual Ctrl+C/Cmd+C instructions and Close. Reopening captures fresh values. Export performs no preference save, remote request, DataStore write, import or default change. Audio, preset catalogues and unrelated/admin settings are excluded.

Schema `GUI-Game.KohlAppearance`, version `1`, is implemented in `ReplicatedStorage/Shared/Util/KohlAppearanceExport.luau`. `effectiveTheme` contains full effective values, including derived fields; `fieldMapping` supplies the `_K.UI.Theme[<field>]` / `theme<field>` patterns and sorted project-base/vendor-derived lists. Base keys map directly to `KohlPrototypeTheme.luau`; inspect installed vendor derivations before converting other resolved values into defaults. `presetLabel` is informational, never a substitute for values. Colors include exact RGB 0–1 channels plus rounded hex; fonts include family URI, weight/style enums; enums include type/name; UDim/UDim2, vectors, tween timing and image URI/string asset IDs are explicit. `limitations` and `limitationCount` report missing/unsupported getters/types; never treat such a snapshot as fully reconstructible. External assets, component code, viewport and platform font rendering remain dependencies.

Actual Solo checks: 60 effective fields, no unsupported values; JSON/type roundtrip; temporary effective FontSize 14→16 appeared in a fresh export while saved settings stayed unchanged, then restored 14 and refreshed on reopen. Normal 720×500 and compact 420×320 native windows inspected, including final JSON brace, complete selection, Close and dynamic font resizing. Explicit text measurement fixed a discovered automatic-size cap; compact field mapping/tab indentation avoided observed long-TextBox display truncation. Three production sources compile and match stopped Studio; fixtures discarded on Stop. No vendor/default edits, clipboard-success claim, published/Mac verification or Director acceptance. [Focused evidence/screenshots](../docs/verification/kohl-appearance-export-2026-10-21.json).

Inspected the actual installed Kohl v0.17.0 Settings, UI, Theme, client source, default theme, Slider, Select and List modules before implementation. The running project theme resolves to GothamSSm, family rbxasset://fonts/families/GothamSSm.json. This was verified from the live FontFace, rather than inferred from the screenshot. Game defaults preserve that font independently of Kohl's personal APPEARANCE settings.

Kohl supports addon modules ([official addon documentation](https://github.com/kohls-admin/kohls-admin/blob/master/docs/custom_commands.mdx)), but this installed version has no supported custom Settings-category registration API. Project-owned GamePresentationKohlClient uses the existing addon delivery mechanism and Kohl's UI constructors/reactive state. It appends two native List categories to dashboard.Settings._scroller and observes dashboard.Settings._input._input for search. These two version-sensitive handles are isolated and guarded in the adapter; unsupported handles warn and leave game defaults active. A dashboard-instance mount attribute prevents duplicate categories when multiple addon containers invoke the adapter. No generated/vendor Source was changed or forked.

Kohl's ADMIN/APPEARANCE controls, Theme/Font/Font Mono/Font Size/Corner Radius/Padding and savedSettings flow remain Kohl-owned. The game never writes K.Data.savedSettings, never changes Kohl's personal theme to apply a game setting, and never stores global values in a user's Kohl preference record.

## Settings and safe ranges

| GAME UI setting | Default | Allowed values |
| --- | --- | --- |
| Font | GothamSSm | GothamSSm, SourceSansPro, Roboto, Arial |
| Font Size Scale | 1 | 0.9–1.1 |
| UI Scale | 1 | 0.9–1.1 |
| Corner Radius | 8 | 0–16 pixels, scaled with UI density |
| Padding / Spacing | 10 | 6–12 |
| Background Strength | 1 | 0.85–1 |
| Panel Opacity | 1 | 0.8–1 |
| Animation Speed | 1 | 0.5–2 |
| Province Labels | On | On/Off |
| UI Animations | On | On/Off |

| GAME AUDIO setting | Default | Allowed values |
| --- | --- | --- |
| Master UI Volume | 50% | 0–100% |
| Interface Sounds | On | On/Off |
| Hover Sounds | Off | On/Off |
| Notification Sounds | On | On/Off; also gates error notifications |
| Interaction Volume | 60% | 0–100% |
| Notification Volume | 60% | 0–100% |
| Warning / Error Volume | 60% | 0–100% |

Sliders and numeric entry share validated values. Fonts preserve authored weight/style; typography and spacing retain information hierarchy. UI Scale adjusts safe typography/navigation/drawer/row density instead of scaling the full viewport and breaking anchored layout. Rounded circles retain their scale-based corners. Animation settings affect short button hover transitions. Province-label visibility still obeys existing camera eligibility. Runtime-created descendants receive current tokens; source templates retain authored base styles to prevent double scaling.

## GUI component contract

Current game visual language: slate panels/wells, warm primary text, muted supporting text, gold actions, red destructive actions, and restrained borders/corners. `ReplicatedStorage/Shared/Util/PrototypeGuiTheme.luau` is the token/component authority; layout remains with existing controllers. Inspect the live game before changing its UI. Reuse helpers rather than copying colors or building another GUI framework.

| Component | Existing helper / pattern | Responsibility |
| --- | --- | --- |
| Panel / urgent offer | `applyPanel(panel, urgent?)` | Slate surface; gold urgency border when purposeful. Keep scrim/modal and input flags owned by controller. |
| Action / destructive action | `applyPrimaryButton(button, enabled)` / `applyDangerButton(button)` | Gold/red versus disabled tokens, wrapped text; caller owns Active/validation. |
| Navigation / Back / Help / close | `applySecondaryButton(button, enabled)` | Well/text tokens; selection/relationship rows keep their semantic controller colors. |
| Input | `applyInput(textBox)` | Well, readable text/placeholder, border/corner; caller owns TextEditable and validation. |
| Game wording | Short lines, one fact each; `Resolver.ShortRelation` / `Resolver.PlainReason` | No paragraphs. Costs, locks and irreversible results stay visible. |
| Progress / value rows | `PanelWidgets.Progress`, `Line`, `Section`, `Note`, `Number` | Shared bars and number rows; callers pass server-supplied values only. |
| Scroll / text | `applyScroll(scroll)` / `applyText(label, Heading/Body/Caption)` | Shared scrollbar and text hierarchy; caller owns measured content/canvas geometry. |
| Dynamic admission | `StyleControl(instance)` through Strategy/GameSettings descendant hooks | Inputs, scrollbars and tagged/named buttons follow the same component style before settings capture base values. Templates stay unscaled; clones receive current presentation. |

Use `ThemeRole` for component semantics, not authorization. Preserve useful state colors, map political/selection/eligibility colors, nonblocking decoration, circular corners and modal scrims. Gold urgent offers, victory emphasis, red errors/hostile relations, map label contrast and compact captions are purposeful exceptions; document new exceptions here. Native Roblox chrome and vendor Kohl controls retain their own infrastructure; project Kohl theme/settings adapter is their integration boundary, not a vendor fork.

Verify changed surfaces beside established screens at normal/compact desktop sizes, including dynamic rows, reopened workflows, empty/disabled/error states and current supported settings. Measure/reflow long text and make controls scroll reachable. Do not hardcode applied font/density values back into base settings or scale templates twice. GothamSSm means `rbxasset://fonts/families/GothamSSm.json`; do not silently substitute a different default family. Static style/compilation checks supplement runtime/visual evidence.

Moderation Players/Reports/report forms deliberately use native Kohl Members-style components and its existing shared-theme mapping, rather than game gold action buttons or presentation-root recoloring. Native fonts, spacing and opacity remain reactive through Kohl UI.Theme; this is the existing vendor integration boundary. [Repair evidence and tested settings](MODERATION_PLAN.md#moderation-repair--2026-10-15).

Set the `SemanticColor` attribute before parenting a color-key chip. GameSettings then skips it, so Panel Opacity cannot fade it away from the color it explains.

### Main map text pass — 2026-12-15

First step of the Director-requested GUI polish. Presentation only; no rule, remote or server change.

- Top bar: Gold, Prestige and Troops each have a column (bold value, secondary-color rate/state). "P n · +x/m" and "REALM n/m · Domination" became "Prestige n" and "n of m provinces to win". Prestige is a runtime clone of the authored Gold label.
- Map key: `OwnershipLegend` is now a wrapping row (your realm, unclaimed, border holder, you; "can attack" was removed 2026-12-16). The water and "fronts are cosmetic" lines were removed; the battle caption now says the province changes hands only when the battle ends.
- Province caption: reserves three lines instead of a fixed 88 pixels, and grows when needed. `Resolver.SelectionText` uses plain wording; `diplomacyAllowed` was added so the caption can omit diplomacy when available. Eligibility logic is unchanged.
- Province names and attack marks now follow the measured map offset instead of a fixed 48 pixels.

Automatically tested: 17 synthetic caption contexts read as intended. Studio tested (Solo, in-memory moderation storage): 1280x719, 1459x652 and 900x600 windows; all four fonts at 1280; 1.1 font/UI scale with 0.8 opacity, with and without the Economy drawer; own land, naval target, one real naval battle through cooldown. No measured top-bar or caption text was clipped. Match-ended text was checked by setting the local attribute only, not by a real match end. The final two wording edits (troop battle wording, liege denial) were checked synthetically; the troop wording was later seen in the live battle recorded below. The liege wording has not been seen with a real liege. Multiplayer and Director acceptance: not done.

Known and left for later steps: the radial menu covers the key/caption near map edges; Kohl popups cover the lower right on join.

### Admin and report windows — 2026-12-15

- **Look:** `KohlPrototypeTheme.Transparency` is 0.04 instead of the preset's 0.2, with the Director's approval. Every Kohl window, dialog and the command bar uses it; Kohl derives its lighter fills from it. All other preset fields are unchanged, and the original `preset.json` is kept as the dated record.
- **Why not 0:** some Kohl dropdown styling checks for a value above zero.
- **Report form:** shorter hints ("Search a name or UserId", "Includes players who left.", "Pick a player to report."). Reporting rules are unchanged.

**Studio tested (Solo, agent):** every Kohl window in the top layer read 0.04 after joining. Report form, Commands, Settings and Reports pages viewed at 1459×652 over the map, Messages and other windows. One self-report was picked, submitted and listed under Reports using temporary in-memory storage. No project script errors; the known Kohl `JumpTo` error remains.

**Automatically tested:** edited sources compile; disk and Studio fingerprints match; `git diff --check` is clean.

**Not tested:** a published server, non-staff accounts, small windows, and reports with real storage. Dated fixtures that expect 0.2 or the old wording were not rerun or updated.

**Noticed, not changed:** in the report list the word "Select" looks like a button but only the name and "+" respond.

### Report player filter — 2026-12-15

- The report form and the admin Players page share one pair of buttons (`scopeTabs` in `ModerationController`): **This server** (shown first) and **All players**. The chosen one is lighter and has a check mark.
- **This server** lists only players present now and searches locally. **All players** is the earlier list: present players plus recorded ones, searched on the server.
- Switching keeps the picked player, the reason and the search text. A picked player who left can still be reported. Reporting rules, storage and staff pages are unchanged.
- **Kohl styling rule:** a control's default property can be Kohl's shared theme state. Never set it through the control (`button.BackgroundTransparency(value)`); that restyles every Kohl control. Pass the control its own value or function when creating it.

**Automatically tested:** source compiles; disk and Studio fingerprints match; `git diff --check` is clean.

**Studio tested (Solo, agent):** temporary in-memory storage with two made-up players who had left. Checked at 963×652 and 1459×652: default view, fast switching, a name with no match in this server, the same name found under All players, selection kept, and a saved report about a player who left. Other controls kept their theme values (0.88). No project script errors.

**Not tested:** a player leaving or joining with the form open (the existing handlers refresh the list), more than one page of recorded players, phone-size windows, real storage and a published server. Not Director-accepted.

## Phone layout — 2026-12-16

Check GUI changes on a simulated phone as well (iPhone 7 is the smallest used so far), with Phone picked on the device card. On a phone: side panels are 40% of the width and nearly full height; map buttons are 40 px high; the province text is a thin strip at the bottom, shown only after a selection; the map key shows while Menu is open; notices sit under the map buttons; two offers stand side by side. New panels should take their place from `DeviceController.Drawer`.

## Lobby — 2026-12-16

`LobbyController` fills one standard panel on the left with the map beside it: the reason someone was sent back (gold), Your match, Play (the tallest button), Host a match, Open matches. Gold means it works now; a full match's Return button is dark. `PanelWidgets.Choices` is a row of choices and `PanelWidgets.ActionRow` a name, a detail line and a button; use them for new lists. `MoveNotice` covers the whole screen in any server during a move, and shows OK only when the move failed. Leaving a match and removing someone take two presses. Before a match, screens shorter than 500 pixels use the space of the hidden top bar.

## Waiting room — 2026-12-16

`WaitingRoomController` fills a standard panel built from `PanelWidgets`. `StrategyPresentationController` places it: panel left, map in the middle, Messages right; a small screen drops the map and the settings scroll. Gold is the chosen setting and Start; the other choices use the secondary button. Guests see the settings as plain lines, and so does everyone in a match without a host, where the bottom button is Ready (gold) or Not ready (secondary). Invite sits beside Lobby and shows only to those who may invite. The `WaitingRoom` attribute hides the top bar, navigation, map key and province text. The match clock sits beside the land needed in the top bar, as "· 18:20 left" or, in the last two minutes before a drop, "· 16 in 1:59".

## Who's who in chat — 2026-12-16

`Shared/Util/ChatIdentity` formats speakers for Messages and the admin Logs; don't color names elsewhere by hand. Ruler colors come from `RealmColors.Readable`, which brightens the map color only as far as dark panels need. Badge names and colors live in `CommunicationsConfig.Badges`. The server picks the badge (`CommunicationsPolicy.Badge` for players, `Standing` for observers). Player text must go through `ChatIdentity.Typed` and `Safe` before rich text. The shared theme turns rich text off on the transcript, so `CommunicationsController` turns it back on.

## Messages and Players — 2026-12-15

**Messages**

- `CommunicationsController` now lays out its own panel; `StrategyPresentationController` only sizes the drawer. The chat box takes whatever space the conversation list leaves.
- Conversations are left-aligned rows ordered Diplomatic, Council, Allies, Direct, then ended chats. The open one is gold; others show "2 new" when unread. Rows stay in place between updates. They own their colors, so `ThemeRole` is cleared on them.
- Chat names and speaker colors: see "Who's who in chat" below. Ended chats keep their name instead of showing an internal ID.
- The line repeating the open chat's name is gone. Notices ("No neighbors to message yet.") clear after six seconds.
- Help moved beside the title. The `[SYSTEM]` channel explanation and `help` command are unchanged, as the design requires.

**Players**

- Columns are Ruler, Title, Allegiance, Provinces and To you; headings and rows share one set of positions. Below 720 pixels each row becomes a short card.
- Each row now holds everything the old footer repeated, so the footer and row selection are removed. The `@username` shows only when it differs from the display name; on small screens a long one can be cut short.
- The window is only as tall as its players need. `RealmOverviewView` (data and sorting) is unchanged.

**Studio tested (Solo, agent):** a real message typed into the box by script, sent by clicking Send and received through native chat; Help, neighbor list, empty-neighbor notice, Observer, ended chat, sort by Name and Close by clicking. Busy lists used synthetic conversations and a temporary Studio-only stand-in for the player data, since removed. Viewed at 1459×652 and 963×652, and at 700×500 with 1.1 text and UI scale and 0.8 opacity. No clipped text in any of the four fonts with one real player listed. No project script errors; the known Kohl `JumpTo` error remains.

**Automatically tested:** edited sources compile; disk and Studio fingerprints match; `git diff --check` is clean.

**Not tested:** real messages between players, the unread count, real multi-player lists, blocked or failed sends, and touch input. The "Chat closed. /report works" hint is cut short on the smallest window. Dated fixtures that read the old layout were not rerun or updated.

## Realm menu — 2026-12-15

- **Layout:** `Main` now uses `PanelWidgets.Content`. Order: liege, vassals, council seats, combat bonuses, realm tree, "What you may do", "What your vassals may do". Sections with nothing to say are hidden, so a ruler on their own sees three lines.
- **Realm tree:** marks "You" and "Council" beside names, replacing the separate council member list.
- **Vassal permissions:** each vassal has two side-by-side buttons that show the current state ("Wars: allowed", gold; "Treaties: blocked", plain). Buttons stay in place between updates. A refusal shows for six seconds; an accepted change shows on the button only. The server still decides every change.
- **Beaten rulers (2026-12-16):** "What you may do" gains a "Break free" line ("In 4:12", "Not yet", "Ready") and one note saying what to do next. A ruler you beat shows "Yours for 4:12" beside their name; their wars button reads "Wars: always" and is disabled. Values stay short enough for one line at 963 wide and 1.1 scale.
- **Ownership:** `PoliticalHierarchyController` draws the list and tree, `PoliticalPermissionsController` the permissions. `PoliticalCouncilController` now only receives council data and fires `Changed`.
- **Top bar:** reads `RulerName` and `RulerTitle` attributes instead of parsing Realm text. The old Studio labels (`SelfHeader`, `SelfInfo`, `TreeHeader`, `TreeScroll`) are hidden, not deleted.
- **Server:** two refusal messages in `PoliticalPermissionsService` are shorter. Rules are unchanged.

**Studio tested (Solo, agent):** the real lone-ruler view; liege, two vassals, a sub-vassal and councils with synthetic payloads; one real click on a treaties button sent exactly one correct request, and the server refused it because the vassal was not real; the refusal cleared by itself; match-over state greyed the buttons. No clipped text in any of the four fonts at 963 width or at 1.1 text and UI scale with 0.8 opacity; also viewed at 900×600. No project script errors; the known Kohl `JumpTo` error remains.

**Automatically tested:** edited sources compile; disk and Studio fingerprints match; `git diff --check` is clean.

**Not tested:** an accepted permission change with a real vassal, multiple clients, a real match end or eliminated spectator, and touch input. Dated fixtures that read the old labels or messages were not rerun or updated.

## Titles and Economy — 2026-12-15

- **`PanelWidgets`** (new client module) supplies shared section names, label/value lines, progress bars, the title ladder and number formatting (thousands separators, at most two decimals). Bars carry `SemanticColor`, so panel opacity does not fade them. Finished bars use `accentGold`; unfinished ones use `action`.
- **Titles:** ladder of the four titles, realm provinces and Prestige bars, what is left, and an estimated wait at the current rate. The server still decides eligibility. `EstablishButton` now sits inside the panel's `Content` frame.
- **Economy:** gold, payout timer, then income from provinces, Farms and title bonus. The payout bar steps once a second when animations are off.
- **Server:** the player's own Economy snapshot adds `provinceCount` and `provinceIncomeGoldPerMinute`. Income calculation and payouts are unchanged.
- **Top bar:** reads `PersonalGold` and `PersonalGoldIncome` attributes instead of parsing Economy panel text. The old Studio labels (`TitlePanel.Body`, `EconomyPanel.Body`, `EconomyPanel.Context`) are hidden, not deleted.
- **Match end:** `VictoryController` measured some Roboto weights with `Enum.Font.Unknown`, which threw an error. It now falls back to Roboto.

**Studio tested (Solo, agent):** a real run to four provinces and 201 Prestige, a Farm built, Duchy established by clicking the button, next title and 0.5% bonus shown, income lines adding up to the total (20 + 2 + 0.11). Conquests and recruiting in that run were sent as normal client requests, not clicks. Viewed at 963×652, at 1.1 text and UI scale with 0.8 opacity, and at 700×500. No clipped text in any of the four fonts at the 963 width. The highest title used a synthetic payload; match over used a client attribute. After the font fix, no project script errors remain; the known Kohl `JumpTo` error does.

**Automatically tested:** edited sources compile; disk and Studio fingerprints match; `git diff --check` is clean.

**Not tested:** multiple clients, vassal land in the province count, a real match end, and touch input. Dated fixtures that read the old labels were not rerun or updated.

## Province menu and short text — 2026-12-15

Director request: a smaller province menu that stays on the map, and less text everywhere, with the point still clear.

**Rules going forward:** one fact per line; no paragraphs in game menus; a button states what it does and its amount. Costs, locks and consequences that cannot be undone always stay visible.

- **Province menu:** `ContextRadialController` draws a solid two-column card (92×30 buttons × UIScale) beside the province, flipped or clamped to stay inside the map, following zoom and pan. The card now blocks map clicks (`MapInputThroughBackground=false`), superseding the 2026-10-11 click-through background. The duplicate Realm action is merged into Info.
- **Wording:** context panels, Military, Titles, Economy, Realm, Councils, permissions, Diplomacy, Messages, Players and Victory; WarfareService, BuildingService and MilitaryService messages (text only; war notices now use province display names). `Resolver.ShortRelation` gives the display wording; `context.relation` labels are unchanged.
- **Button stability:** menu and panel buttons are reused while the same content refreshes. They were previously destroyed and rebuilt on every state update, which could lose a click. One missed Build click was seen before this change; that cause is inferred, not proven.
- **Build cards** measure their height at the applied text size.

**Studio tested (Solo, agent):** own and unclaimed menus, Info, Build, Recruit, Titles, Realm, Economy, Messages and Players viewed at 1459×652 or 963×652; real construction; real land conquest (375 against 300) and real sea attack (329 against 300) through to capture. Rival, liege, vassal, council and betrayal views used synthetic display payloads, not real rulers. At 900×600 with 1.1 text, 1.1 UI scale and 0.8 opacity: menu flip and zoom, Build, battle, sea attack and Realm; the Build panel reported no clipped text in SourceSansPro, Roboto or Arial. No project script errors; the known Kohl `JumpTo` error remains.

**Automatically tested:** edited sources compile; disk and Studio fingerprints match; `git diff --check` is clean.

**Not tested:** multiple clients or accounts, real treaties, vassals or betrayal, the repair and Capital-move building states, a real match end, and touch input. Dated fixtures that expect the old wording or radial size were not rerun or updated.

Fixed later on 2026-12-15: notices sit over the map's key, left of Recenter, and size to their text; the Map tab closes province panels; the workflow panels' outer background uses the shared `panel` color.

### Province menu buttons — 2026-12-16

Color says whether an action works right now from where you are (`ready` on each action, Director rule): gold works, dark doesn't. A dark button still opens its panel, which says why, so it keeps `Active` and uses the `Unavailable` theme role. Betray and the Break buttons use the danger style. The main action (`Resolver.MainAction`) comes first and Info last. Back and Cancel stay secondary. The heading's second line is `Resolver.HolderText`: who holds it, then your tie to them if there is one. The caption under the map adds only what the menu doesn't show.

### Province panels — 2026-12-16

Facts are `PanelWidgets` label and value rows; sentences take the whole width. Build buttons are cards: what pressing it does and costs in bold, then what you get.

### Council in the Realm tab — 2026-12-16

Each council lists its members, then "Buying a vassal's land" with who decides, then one note. Open votes sit above everything else. The vote card is hidden while the Realm tab is open.

### Battle slider — 2026-12-15

`CommitmentBar` spaces any number of stops evenly. Battles use six, ending at 100%; recruiting and lords use five.

### Message alerts — 2026-12-15

`CommunicationsController` sets the `UnreadMessages` attribute on the screen; `StrategyPresentationController` shows a round "!" in `danger` on the Messages tab while it is true. Map attention markers sit just above the province name, except at the map's edge when the province is off screen.

### Ruler crests — 2026-12-15

A crest is a round badge in the ruler's own color with their initial. Yours is larger with a gold ring, explained in the map key as "You"; AI lords' are smaller, and AI rulers' are the same size as players'. The colors and round shape are purposeful exceptions to the theme. Crests sit above the province name. Crests go below the name when an alert is showing. Hovering shows the ruler's name. Your trip shows its remaining seconds under the crest and in the selected province's caption. Checked at 1.1 text and UI scale and at 1459 and 963 wide.

**Riding to a fight (2026-12-16):** attack panels show the ride, and the sail for sea attacks, then close so the crest can be followed. The battle panel opens on arrival unless the player is doing something else by then. An away defender sees one button, "Ride there (12s)", in place of the troop bar.

**Helping an ally (2026-12-16):** `AllyHelpNotice` is an urgent panel where notices appear, dropping below one that is showing. It has one primary button ("Ride to help") and "Not now", stays until the battle closes to you, and opens the battle panel. Everyone on your side gets one line there, attacking or defending: "Vee sent 120", "Vee is on the way to help".

### Lord loyalty — 2026-12-16

A liege's panel for their own AI lord is shorter than other rulers': who rules it, "Your vassal · Uneasy", one reason, then troops, gold and share. The gift button stays one line and says why it can't be used, such as "Gift sent. Wait a minute".

A leaving lord uses the shared notice at the top and a gold "!" marker that stays until the warning ends and opens their panel, which counts down and adds "Go there now". A free lord reads "Independent lord", with no realm lines, treaties or messages.

### Give land — 2026-12-15

Uses the province panel and its action buttons, one button per player vassal. The offer reuses the vassalage offer card and overlay with the header "Land offer"; the overlay shows one card at a time. Economy rows are "From your vassals" (AI lords and players) and "Paid to your liege". A council vote uses the same card with "Yes" and "No"; its time left goes in the title because the card fits two lines of text. Buying land uses the province panel.

### Go here — 2026-12-16

Build, Recruit and Appoint lord stay open from anywhere, so you can look before riding. Away from the province they say "You have to be here to …" and the first button is "Go here (13s)". On the way they count down, and turn back into the normal panel on arrival. Recruit also has a "Cheaper in …" button, which reuses the primary button style.

### Regions — 2026-12-16

Selecting a province outlines its whole region in near-white, a purposeful exception like the gold ring, and nothing is drawn when nothing is selected. The caption's first line and the Info panel say who holds it; Info also has a line for the island. Place names show in the top bar, province panel, Realm page and player list, where they go on a second line. Map layers need a clear height gap (the outline sits at twice the land's thickness), or they hide parts of each other from the map camera.

### Land limit text — 2026-12-15

Economy has a "Land limit" section with one row, such as "Land you run: 5 of 4", and a "From your vassals" row when there is one. Info and Build say "Over your limit: earns no gold".

### Appoint lord panel — 2026-12-15

Uses the province panel, its action buttons and the shared commitment bar with stops 0, 25, 50, 75 and 100%. Names of AI rulers end in "(AI)" on every screen. Checked at default and at the largest font and UI scale, and at window widths of about 1460 and 960 pixels.

## 3D map look — 2026-12-16

- The map fills the screen behind the interface; the top bar, navigation, key and caption keep `panel` backgrounds so text stays readable over land.
- Province names sit on a `panel` plate at 0.3 transparency, in their realm's readable color mixed with white. This plate is the exception to plain map text.
- Land shows natural colors up close and takes on realm colors as you zoom out. Border strength shows the tie: realm, vassal, same ruler.
- Selection is gold and its region near-white, as on the flat map. A failed attack outlines the province in `danger`.
- Riders, sails and banners wear the ruler's own crest color. Crests float above them and never cover the name of the province they stand in.
- With Animations off, the camera and battle lines jump instead of moving; riders and ships keep their place on the trip but hold still.
- Buildings show their level by size, not numbers; hovering gives the exact level. Level numbers appear for the whole map at once when icons take over. With Animations off, new levels appear at once, windmills stop and damage shows without smoke.
- The section below describes the flat map, still available through `flatmap`.

## Map look — 2026-12-15

Second polish step. Presentation only; ownership, selection, eligibility and geometry rules are unchanged. Unclaimed land stays neutral gray as Game Design requires.

- Light: the viewport used a directional light pointing straight down, which glared into the top-down camera and added about 35% white to every color. It is now flat ambient light, so parts and key chips show their configured colors.
- Sea: the backdrop is the sea color and is opacity-exempt. The smaller `AuthoredWater` plane was removed; routes use polygons and water definitions, not that part.
- Palette: the 16 automatic realm colors were retuned for separation. Before, the closest pair differed by 6.5 (CIEDE2000) and several were near-twins.
- Borders: a holder's rim is a 35% darker shade of the holder's color, so neighboring lands of one realm stay visible. The battle front uses the same shade.
- Names: one size for the whole map, measured against the land. A crowded name shifts by one line, then hides only if it still collides. The selected province has priority. `Theme.AppliedTextSize` supplies the measured size; MapBuildingMarkers respects the shift.

Studio tested (Solo, in-memory moderation storage): 32/32 names at 1459x652 and 963x652; 29/32 at 900x600; 21/32 there with 1.1 font and UI scale, and 30/32 at 1459x652 with maximum text. All four fonts: no overlap. Zoom, recenter, selection outline, 0.8 opacity, name toggle and one real land conquest (front, transfer, new border) passed. All 16 colors and a realm/subject layout were viewed using display-only synthetic client payloads, not real players. Not tested: names beside built structures, multiple clients, color-vision deficiencies. Director acceptance pending.

## Authority, replication and persistence (service contract)

GameSettingsService owns cloned defaults, authoritative runtime values and monotonic revisions. GameSettingsRequestEvent accepts Ready, Set and category Reset; the server uses the actual Player.UserId and rechecks AdminConfig.CanConfigureGame for every mutation. Unknown keys/actions, wrong types, NaN/infinity, invalid fonts and out-of-range values are rejected. Requests are throttled per player, with cleanup on leave. The controller coalesces drag updates and serializes resets; a reset cancels unsent edits for that category.

The explicit project owner and actual experience creator may configure. For group experiences, only Kohl's trusted server-resolved creatorId is used. SuperAdmin/GameTester access allows viewing, not editing; ordinary players have no category admission. Client-supplied ranks, owner flags/UserIds and attributes grant no authority. Role changes refresh UI admission, independently of mutation validation.

Sanitized snapshots replicate to all clients, including late Ready requests, so presentation is server-wide. GameSettingsController applies values through PrototypeGuiTheme and GuiSounds; gameplay controllers do not read Kohl. Creator-only category resets require a second click within five seconds.

No suitable game persistence infrastructure exists in this checkout. This pass deliberately uses runtime-only state with source defaults: a new server starts from defaults. Kohl Use Saved Settings remains personal Kohl behavior. Future persistence requires a separate game-owned, versioned global-settings record with validated load/save, creator authorization, failure handling and an explicit multi-server update policy. No DataStore or Studio API setting was enabled for this task.

## Reused audio

Game-owned SoundGroup GameGuiSounds isolates game audio from Kohl. Assets were inspected in the installed sound set, copied as IDs into the semantic layer, preloaded and verified loaded with positive duration. Master and semantic group volumes combine; disabled flags suppress playback. Short semantic debounces avoid bursts.

| Semantic sound | Roblox asset ID |
| --- | --- |
| Click | 10128760939 |
| Select | 10066968815 |
| Open | 10128766965 |
| Close | 10066914500 |
| Confirm | 17208209318 |
| Hover | 17208339919 |
| Error | 17208353912 |
| Notification | 17208372272 |

Central wiring covers active game buttons, opening/closing panels, territory selection, offers, result toasts, Victory and admin feedback. Hover is off by default. This pass adds no music or gameplay audio.

## Files and integration

New source: Shared/Config/GameSettingsConfig, Shared/Util/GuiSounds, Services/GameSettingsService, Services/GamePresentationKohlClient and Controllers/GameSettingsController. Existing changes: PrototypeGuiTheme, AdminConfig/AdminService, both bootstraps, StrategyPresentationController, RealmOverviewController, TerritoryMapController, AdminFeedbackController and CommunicationsController. Communications/admin text reflows on live font/size changes; existing transport, gameplay authority and actions are unchanged. GUI assets remain Studio-managed; StrategyBackground is a noninteractive runtime game frame.

## Verification

All 70 project Luau sources compile with Luau 0.740; git diff --check passes. Final comparison confirms all 15 changed/new production sources match Studio, both existing bootstrap classes are preserved, and temporary verification executables are removed from the active place.

Temporary verification scripts and captured output/screenshots are preserved under docs/verification/game-presentation-*. Scripts are evidence/reproduction fixtures, not production bootstraps.

- Normal server Script: 161 assertions passed for all settings, numeric limits/defaults, malformed values/keys/actions, owner admission, trusted SuperAdmin tester-only access, preserved explicit tester IDs, ordinary denial, reset and snapshot-copy isolation.
- Normal owner client LocalScript: final 99 assertions passed using actual request remotes and server acknowledgements. All four fonts, live values, dynamically cloned rows, template/base scaling, labels, opacity/background, eight loaded sound assets, playback/mutes/volumes and queued-edit reset were covered.
- Real Local Server with three clients: all 17 values matched at minimum/maximum/default snapshots; all clients were read-only, with one category of each type. Real client Set/Reset spoof requests carrying owner/rank/attribute claims left server revision and values unchanged. See multiplayer output.
- Ordinary admission projection: because synthetic Studio negative IDs intentionally count as GameTesters, a temporary server-only IsGameTester projection made one real client ordinary. Its categories hid and real spoof requests were denied; the projection was restored. Visibility checks wait for the reactive UI frame. This is not a published ordinary-account test.
- Native Kohl controls: live province toggle and game Corner Radius 8→12 worked while Kohl APPEARANCE stayed at 8; reset worked. Search matched both native/game corner rows and game audio rows, scrolling worked, and Commands/Bans/Members/Servers/Logs/Settings/About loaded. Creator rank and existing GameTester help worked. Personal Kohl appearance preview remained separate and was canceled without saving.
- Visible Realm Overview rows resize on theme changes; the targeted live-density fixture passed 0.9/1.1/default without closing/reopening the overlay.
- Responsive min/max/default checks: VGA 640×480, HD720 1280×720 and custom wide 1920×720. Actual usable ScreenGui dimensions exclude Roblox topbar inset; output records those exact dimensions. Each profile checks navigation text/bounds, drawers/buttons, long Communications canvas, generated Realm Overview row text, long Victory text and real adminhelp result canvas.

Existing disabled Studio API/HTTP warnings prevent backend verification of Kohl saved preferences. The unrelated Model To Pixel plugin reports MainTextShadow on session stop. Neither warning was addressed by changing security settings or vendor code. Subjective font/audio feel, a real published ordinary account and live group-creator resolution remain Director/playtest verification; no agent test is Director acceptance.

## 2026-10-13 component follow-up

Shared helper/descendant admission now covers authored and generated ordinary game controls without changing permissions. Final owner runtime checks exercised all four fonts, 0.9/1.1 font/UI density and 0.8 opacity at VGA/HD720, then reset defaults; native GAME UI/GAME AUDIO categories were inspected. Synthetic multiplayer clients retained `canConfigure=false`. Measured Titles/map captions fixed observed clipping. Full current scope/evidence and semantic exceptions are recorded in [GUI_UX_SPRINT.md](GUI_UX_SPRINT.md#playable-match--gui-consistency-milestone--2026-10-13); older settings verification retains its date/scope. Director visual/audio approval and published-account limitations remain.

### Commitment bar admission — 2026-10-13

The dynamically created CommitmentBar uses existing Caption text roles, theme stroke/gold/disabled colors and settings admission in existing drawers. One active Frame blocks map input; its five labels are not independent preset buttons. Retired numeric commitment controls are hidden/inactive; recruitment input remains unchanged. [Verification](GUI_UX_SPRINT.md#rank-gold-bonuses-and-fixed-stop-commitments--2026-10-13).

### Political council section — 2026-10-13

Dynamic CouncilHeader/Body inside Realm use shared Caption/Body roles with left-aligned text. StrategyPresentation measures council/current-ruler height and width within scrollbar margins; existing outer Realm scrolling handles five-seat own/direct-liege councils on compact desktops. No new screen, color exception, numerical authority display or interactive permission control. Theme/layout evidence is in AI/OPENFRONT_PLAYABILITY_REVIEW.md's political foundation section.

### Recruitment bar admission — 2026-10-13

Military's recruitment surface reuses CommitmentBar with its own25/35/50/75/100 stops; default commitment choices are unchanged. Caption, measured existing CostLabel, primary Recruit and outer scroll follow existing theme/settings/input guards. Numeric/Max instances remain hidden and disabled for recovery. No separate progression or recruitment panel. [Evidence](GUI_UX_SPRINT.md#fixed-stop-affordable-recruitment--2026-10-13).

### Native communication/moderation controls — 2026-10-15

Chat-only CoreGui suppression retains Roblox/Kohl menus and custom Messages. Reports removal/search and Servers JobId search use existing native Kohl theme/components; compact label wrapping is an intentional native integration, without global recoloring. Voice/microphone removal remains blocked on manual privacy settings. [Scope, actual UI evidence and limitations](MODERATION_PLAN.md#native-chat-report-removal-and-server-search--2026-10-15).
