# Marching armies, captured rulers and succession

Status: **Part 1 approved by Cody on 2026-12-24 with every recommended choice (1A to 1D), and clashes 3, 4 and 5 answered as suggested. Step 1, sent armies, is built and accepted. Step 2, the [soldiers](2026-12-24-army-look.md), is built and agent-tested, and Cody has not seen it in the game; step 3 is not built. Parts 2, 3 and 4 are not approved.** The parts are designed together and approved and built one at a time.

Cody's additions: armies in step 2 march in **columns along the road with banners**, not in a clump; he sees the soldier model before anything is uploaded; and before Part 3, look at execution again and show him when a captor would choose ransom instead, because execution costs a captor with no AI lords almost nothing.

**Choice 1C was replaced by Cody on 2026-12-24:** a led army moves at the ruler's speed (25 map units a second), a sent army at half that (12.5), going out and coming home. Sailing is unchanged.

How step 1 differs from the text below: a sent army needs at least 50 troops (Cody kept this), can be sent while its ruler is in a battle but not from a ship, and is drawn with today's rider and a square badge (I to IV) until step 2. A betrayal still rides at the ruler's speed and picks its troops on arrival.

How to read this: **Your rule** is what Cody asked for. **Suggested** is a number or detail the agent picked; change any of them. **Choice** needs Cody's answer, and the recommended option is marked. The choices are collected [near the end](#your-choices).

## The whole idea in one minute

You send troops marching, or you ride with them. Riding with them makes them 10% stronger, but if you lose you may be captured. Your captor can bargain, wait or execute. You can pay, wait or hope for a rescue. If you die with a Capital, you play on as your heir. If you die without one, you start again as a landless Lord under your captor, with 300 troops and a real way back. Nobody leaves the match.

## Where your rules clash

Nothing was dropped. Each clash needs a yes or a different answer.

| # | The clash | Suggested answer |
| --- | --- | --- |
| 1 | **A ruler captured when their Capital falls can never have an heir**, because the Capital has just gone. So succession laws only matter for rulers captured in other battles. | Keep it. Losing your Capital is the worst way to be caught. |
| 2 | **With no council, Capture then Execute beats Vassalize.** Vassalize already adds the loser's land to your realm. Execution adds the same land and makes it yours outright. | The 3-minute wait in [Part 3](#the-late-match-problem), plus the costs of execution. |
| 3 | **+10% against empty land is not a gamble.** Militia can't capture anyone, so leading would always be right. | Choice 1A: the bonus counts only where you can be captured. |
| 4 | **Bigger models give away army size**, but exact counts stay hidden. | Four wide size groups. Only the owner sees the number. |
| 5 | **Armies without a ruler replace two rulings:** "a ruler must be present to fight" (Dec 15) and part of "leaving the front is a choice with a risk" (Dec 16). You could attack while recruiting at home. | Replace them for attacks only. The risk moves: troops that are away can't defend. |
| 6 | **Losing your last province while fighting there** would make you both beaten (a vassal of the winner) and their prisoner. | Beaten wins. You serve them and are not captured. |
| 7 | **A new life could get stuck.** After taking a first province the ordinary rules return, and the captor could switch off your permission to attack. | Treat the new life like a beaten ruler, who can always attack outside the realm. |
| 8 | **Leaving and rejoining beats a new life.** A returning player gets a free province, 350 troops and independence. | Choice 3E. |
| 9 | **Some players can never have an heir.** A Capital can't be placed once another player's realm is next door. | Leave it for now. Starts are already spread out, and one execution per match limits the harm. Look again after a playtest. |
| 10 | **AI rulers can't take vassals**, so they can't be captors under your rules. | AI rulers never capture and are never captured. |

---

## Part 1: marching armies

**Your rule:** pick a province and a number of troops. They march along the roads as a visible group, bigger for bigger armies. Troops can attack without their ruler. A ruler who fights in an attack gives +10%, and each vassal ruler who joins about +1%.

**How it plays**

1. Select a province to attack and press **Attack**.
2. Pick troops on the slider you already know, then **Lead them yourself** or **Send them**.
3. The army marches from where your ruler stands. The number is locked, as with ships today.
4. When it arrives, the battle starts and the defender gets the usual 40 seconds.

**After the battle**

- **You led and won:** you and your troops are in the new province, as today.
- **You led and lost:** you and the survivors are back where you set out, as today, unless you are captured.
- **You sent them:** the survivors march back to wherever you are now. They can't be used until they arrive.
- **Call back:** possible on the road, not at sea.

**What you can't send armies to do.** Defending still needs its ruler there, so sending troops to your own land would do nothing. The button appears only on land you can attack.

**Defending while your army is away.** You have only the troops with you. The 100 local fighters and the castle still help, as today.

**Sea.** Works as today, with or without you on board. If a fleet loses after landing, the ruler who sailed with it can be captured.

**What others see**

| Troops | Group on the map |
| --- | --- |
| Under 150 | 3 soldiers |
| 150 to 399 | 5 |
| 400 to 799 | 8 |
| 800 or more | 12 |

- A led army has its rider in front. A sent army has a banner and no rider. The server sends other players only the size group, never the number.
- Phones draw about half as many soldiers. If 16 players and 6 AI rulers all marched at once it would be at most 38 groups. That must be measured on a real phone before you see it.
- The soldier is a new Blender model. Uploading it needs its own yes.

**Vassals riding along.** Your direct player vassals see "Vee marches on Stoneford. Ride along?" They must reach the battle before troops are locked. Each adds +1%, up to 5 (suggested). They can be captured if you lose. Honest warning: +1% is small for that risk, so expect it mostly from loyal friends.

### How the bonuses stack

Suggested: the ruler and riders add together (10% + 1% + 1% = 12%), and that multiplies with today's bonuses, as those already do.

| Attacker | Today | Leading | Leading, 5 vassals riding |
| --- | --- | --- | --- |
| Independent, no Capital | +0% | +10% | +15% |
| Independent, Capital level 3 or more | +15% | +27% | +32% |
| Vassal with the largest bonuses (liege has 5 vassals, own Capital level 3 or more) | +31% | +44% | +51% |

The strongest matching defence today is about +45% (level 5 Capital, 5 vassals), plus a castle. So a full stack is about even with an equal army at its strongest, and a castle tips it to the defender.

### What +10% is worth

Battle rolls vary only by about 10%, so +10% is big. In an even fight against a player with no Capital, you win 62% of the time without your ruler and 92% with. At +5% it would be 80%.

### Choices for Part 1

- **1A. Where does the bonus count?**
  - **Only against players and their vassals, where capture is possible (recommended).** No risk, no bonus.
  - Everywhere. Taking a first empty province with 350 troops goes from 93% to 100%, and AI rulers get easier.
  - Everywhere, with militia raised from 300 to 330 to cancel it out.
- **1B. How many armies?**
  - **One sent army, plus yourself (recommended).** Two things to watch at most.
  - Two sent armies, plus yourself. More to manage, and undefended land falls faster.
  - One in total, led or sent. Simplest, but sending an army ties you up.
- **1C. How fast?** *(Replaced on 2026-12-24: led 25, sent 12.5.)* Rulers riding alone stay at today's speed.
  - **Slower, 15 map units a second (recommended):** 5 to 12 seconds to a neighbour, long enough to see. In the simulation it changed land held at 10 minutes by 0.1 province or less.
  - Today's 25: 3 to 7 seconds, easy to miss.
- **1D. Do riding vassals bring troops?**
  - **No, only themselves (recommended).** Today a liege can't use a vassal's troops.
  - Yes, up to 100 each. Worth the vassal's risk, but five vassals add 500 soldiers and big realms snowball.

---

## Part 2: capture

**Your rule:** rulers on the losing side can be captured, more likely the worse they were outnumbered. A prisoner is held for 5 minutes at most.

**Who can be captured.** Any player ruler who took part in a battle in person and lost it: attacker, defender, riding vassal or helping ally. Each is rolled separately. A ruler who only sent troops is safe.

**Who holds them.** The ruler who started the attack, or the owner of the defended land. If that land belongs to an AI lord, its liege holds them. A captor doesn't need to have been at the battle.

### The odds

"Outnumbered" compares people: troops and local fighters on each side, not castles or bonuses. Both sides' numbers are already shown to the fighters after a battle, so this reveals nothing new.

Suggested chance = 60% ÷ (1 + ratio^1.7), where ratio is the loser's people ÷ the winner's.

**You attack and lead:**

| Your troops to theirs | Captured, if you lose | Win: sent / led, no Capital | Captured overall | Win: sent / led, level 2 Capital | Captured overall |
| --- | --- | --- | --- | --- | --- |
| 1 to 2 | 46% | 0% / 0% | 46% | 0% / 0% | 46% |
| 0.8 to 1 | 36% | 0% / 13% | 31% | 0% / 0% | 36% |
| 0.9 to 1 | 33% | 19% / 58% | 14% | 0% / 1% | 32% |
| Even | 30% | 62% / 92% | 2% | 2% / 20% | 24% |
| 1.1 to 1 | 28% | 92% / 100% | under 1% | 20% / 60% | 11% |
| 1.2 to 1 | 25% | 100% / 100% | under 1% | 56% / 89% | 3% |
| 1.5 to 1 | 20% | 100% / 100% | under 1% | 100% / 100% | under 1% |
| 2 to 1 | 14% | almost always wins unless there is a castle | | | |
| 3 to 1 | 8% | | | | |
| 10 to 1 | 1% | | | | |

**You defend in person, no Capital, against a ruler leading:**

| Their troops to yours | You lose | Captured overall |
| --- | --- | --- |
| 0.8 to 1 | 13% | 3% |
| Even | 92% | 28% |
| 1.5 to 1 | 100% | 40% |
| 2 to 1 | 100% | 46% |
| 3 to 1 | 100% | 52% |

From 400,000 simulated battles a row, using the game's real formula. **The gamble is that you don't know the other side's number.** The game never shows a capture chance before a battle, because that would reveal it. A tip can say "Lose an even fight and you're caught about 1 time in 3."

A defender who hasn't sent troops can still ride away, as today. So running from a hopeless fight is a real choice.

### When a Capital falls

**Your rule:** the winner chooses **Vassalize** (today's rule, the default) or **Capture**.

- They have 15 seconds (suggested). No answer means Vassalize.
- **Capture:** the winner takes the Capital's province, but the loser doesn't become a vassal. They keep the rest of their land and their own vassals while held. The winner swaps a sure vassal for a gamble.
- This choice replaces the capture roll for the Capital's owner. Others on the losing side still roll.

### Life as a prisoner

You are held for up to 5 minutes, and the clock is on screen. You are held in the captor's Capital. With no Capital, it is the captor's province with the best castle, otherwise the one nearest the battle. Everyone can see where.

**Still yours to do**

- Bargain, and talk privately with your captor.
- Send your army to attack, including to free yourself.
- Deals, messages, council votes, giving and buying land, and telling lords what to favour.
- **Your marshal** looks after one province: your Capital, or the province with your best castle if you have none (choice 2C). Your troops gather there.

**What you lose**

- You can't ride, lead or be anywhere else.
- You can't visit your AI lords. Under today's rules, any lord you haven't been near for 5 minutes loses 8 loyalty a minute.
- You might be executed.

**Fair play while held.** The captor's realm can't start an attack on the prisoner's own land. Everyone else can. So nobody captures a ruler and then walks through their empty land, and holding someone has a price.

### Three ways it ends, each with a downside

| | Captor | Prisoner |
| --- | --- | --- |
| **Ransom** | Gets paid, but a rival walks free and is safe from capture for 5 minutes | Pays about four minutes of income, and is free now |
| **Execute** | No ransom, no more prisoner gold, and the [costs of execution](#what-execution-costs-the-captor) | An heir, or a new life |
| **Wait 5 minutes** | Only the small income. Can't attack their land. May be raided | Pays nothing, but is stuck for a sixth of a 30-minute match, never knowing if the captor will strike |

Execute unlocks after **1 minute** and at least one offer (suggested). That leaves time to talk and for a rescue. It takes two presses.

### The trade menu

**Your rule:** the captor asks for any mix of provinces, gold and troops. The prisoner accepts or refuses.

- Three rows: tap provinces, slide gold, slide troops. Then **Offer**. A bar shows **Low, Fair or Steep**, as in Bannerlord. It uses only the prisoner's rank, which is public.
- One offer at a time, 30 seconds to answer. After a refusal the captor can change it and ask again.
- The captor never learns what the prisoner has. If the prisoner can't afford it, only they see why, and the captor just reads "Refused".
- The prisoner can't send an offer back. They can say what they'd pay in the private chat.
- Not on the table: a Capital, a last province, land under attack, or land with ships leaving. Troops only up to the captor's free army room.
- Everything is checked again on Accept, and everything moves at once.

**Fair ransom** (suggested), about four minutes of that rank's usual income:

| Rank | Usual income a minute | Fair ransom | Prisoner gold a minute | For the full 5 minutes |
| --- | --- | --- | --- | --- |
| Lord | 10 to 17 | 60 | 2 | 10 |
| Duke | 17 to 37 | 120 | 4 | 20 |
| King | 29 to 74 | 220 | 6 | 30 |
| Emperor | 55 to 106 | 400 | 10 | 50 |

Usual incomes come from the match simulation with 4 to 16 players. In the bar, 1 troop counts as 1 gold (today's basic price). A province counts as 300 gold plus its buildings, the value the game already uses when land is bought. Prisoner gold comes with normal pay. It ignores the land limit and title bonus, and none goes to a liege.

**Example: a Lord.** Ash has 3 provinces, 165 troops and 20 gold, and earns 15 a minute. Vee asks for **30 gold and 30 troops** (60, Fair).

- After 45 seconds Ash has 31 gold and can pay.
- Paying costs him four minutes of income. Vee gets 60 instead of the 10 she'd earn by waiting.
- If he waits, he risks execution: with a Capital, one of his other two provinces. Without one, everything.

**Example: an Emperor.** Rook has 11 provinces, 250 troops and 60 gold, and earns 100 a minute. Vee asks for **one border province, 60 gold and 40 troops** (400, Fair).

- Rook keeps 10 provinces and is back in the war at once.
- If he waits, he saves up about 500 gold, but can only spend it where his marshal is, and he can't visit restless lords or lead at his borders.
- If he is executed under Shared out, 5 of his other 10 provinces go to his council.
- Vee gets 400 now, or 50 by waiting, or no gold by executing, but with a rival cut in half.

### Freedom

- **Rescue:** anyone who takes the province where a prisoner is held sets them free. If it is out of reach, bargaining is the way out.
- **Free at once** if the captor is captured, beaten, executed or leaves, or if both end up in one realm.
- **Safe afterwards:** however they get out, a ruler can't be captured again for 5 minutes (suggested). They can still lose land and be beaten.
- Freed rulers appear at their marshal's province.

### Choices for Part 2

- **2A. The Capital falls but its ruler wasn't in the battle. Can they still be captured?**
  - **No, only Vassalize (recommended).** Capture should come from putting your ruler at risk. Otherwise a surprise attack on an empty Capital could cost someone everything.
  - Yes, exactly as you wrote it.
  - Yes, but with the normal capture roll.
- **2B. Whose rank sets the prisoner gold?** Your sentence can be read both ways.
  - **The prisoner's (recommended).** An Emperor is a prize, and small players gain most by catching big ones.
  - The captor's. The leader gets the most, so it helps whoever is already ahead.
- **2C. What can the marshal do?**
  - **Defend, recruit, build and repair in that one province (recommended).** The prisoner keeps playing, in one place.
  - Defend only. Gold piles up, and paying the ransom looks better.
  - Nothing. Closest to "the ruler must be there", but 5 minutes of watching.

---

## Part 3: execution and succession

### What execution costs the captor

Suggested, so it is never free:

- No ransom, and the prisoner income stops.
- All their AI lords lose 25 loyalty.
- They can't capture anyone for 5 minutes.
- Everyone is told who did it.

The screen fades to black with words. No violence is shown, which also keeps the game suitable for Roblox's younger players.

### With a Capital: your heir

"With a Capital" means **you had one when you were captured** (choice 3A).

You carry on at once as your heir, at your Capital: same colour, same player, new name such as "Ash II". You keep your title, gold, deals, AI lords and liege. Prestige is halved (suggested), which only slows the next title. You are safe from capture for 5 minutes.

What happens to the realm depends on your law:

| Law | Your own land | Your player vassals | Your troops | Good when |
| --- | --- | --- | --- | --- |
| **Shared out** (starts on; Crusader Kings' partition) | You keep the Capital and half the rest, rounded up. The others go to your council, strongest first, one each in turn. With no council they go to relatives: ordinary AI lords serving you | All stay, and can't betray you for 5 minutes | All stay | You need your vassals |
| **Eldest takes all** (primogeniture) | You keep everything | Each has 60 seconds to walk away free | A quarter go home | Your land is your strength |
| **Elected** (elective) | You keep everything | Your council votes for who leads. You may lose the top spot | All stay | You trust your council, or it forced this on you |

A fourth, a bigger share for the heir ("high partition"), was left out: with 3 or 4 provinces it gives nearly the same result as Shared out.

**Choosing a law.** One choice in the Realm tab, with one line on each. You can change it every 5 minutes, but not in a battle or as a prisoner (suggested).

- **You rule alone:** you decide.
- **Your council has a say:** you propose, and it votes for 30 seconds under today's voting rules.
- **Elected** needs at least 2 council members. With fewer, Shared out is used.

**An election** lasts 30 seconds. The heir and each council member have one vote each, for the heir or any member. A tie goes to the heir. If someone else wins, they take your place at the top. You and the other vassals serve them, and nobody can betray them for 5 minutes. You keep your own land.

### Without a Capital: a new life

**Your rule:** no heir, whatever the law says. All land goes at once to the strongest council member, or to the victor if there is no council.

You start as a Lord with no land, a vassal of your captor, with 300 troops and 100 gold (suggested, as any new ruler). You stand in your captor's Capital, or their first province.

**What happens to a realm that ends**

| | What happens |
| --- | --- |
| Own land and buildings | To the strongest council member, or the victor. Buildings undamaged |
| Player vassals | Go free, as when a ruler is beaten |
| AI lords | Become independent and keep their province, as when a lord breaks away today. Anyone can conquer them |
| Gold and troops | Lost. The victor gets neither |
| An army still marching | Goes home. The attack is called off |
| Deals, title, Prestige | End |
| If the dead ruler had a liege | A council member who inherits is independent |

### The late-match problem

In the last 2 minutes 8 provinces win. I simulated 200 matches of 30 minutes for each group size, on the real map with 3 AI rulers.

**Your rule as written: how often the match ends the instant an execution hands over the land**

| Players | Every prisoner executed (worst case) | 1 in 3 executed | Of no-council executions after 20:00 (worst case) |
| --- | --- | --- | --- |
| 4 | 4.5% of matches | 1.0% | 8 of 34 |
| 8 | 8.5% | 1.0% | 7 of 40 |
| 12 | 7.0% | 2.0% | 7 of 106 |
| 16 | 6.0% | 1.5% | 8 of 160 |

So it is **uncommon, but real**: up to 1 match in 12, and in a small match nearly 1 in 4 late no-council executions. Most executions, about 65 to 90%, were of rulers with no council. A typical one hands over 2 provinces, sometimes 4.

**Choice 3B, the fix:**

| | Ends a match instantly (worst case) | |
| --- | --- | --- |
| **The land is yours at once, but counts toward winning only after 3 minutes (recommended)** | **Never** | Keeps your rule whole. Everyone reads "Vee's new land counts in 3:00" and can take it: it has only local fighters. In the worst case 4 to 8% of matches were still won when the 3 minutes ran out, but those players don't react to the warning as real ones would |
| The victor gets 2 provinces, the rest become empty | 2.5 to 3.5% | Changes your rule and doesn't fully fix it |
| No executions after 20:00 | 0.5 to 5% | Big realms can still win early this way, and it removes the drama when it matters most |

The same 3 minutes should cover provinces paid as **ransom**, or a losing player could hand someone the win.

**You should also know:** today's rule for beaten players already ends far more matches in one blow, 14 to 41% in this model, because the loser's land joins the winner at once. I changed nothing there. If it bothers you in playtests, the same 3-minute wait would fit.

### Coming back

- **First land:** you can attack anything next to your captor's land, with no permission and no wait. Your 300 troops beat 300 militia 79% of the time, and nearly always beat a player's undefended province.
- **If that fails,** the militia stay weakened for a second try, and your captor can give you land.
- **In the simulation** 74 to 89% of executed players held land again, usually within a minute and a half. The rest mostly ran out of match or lost their first fights.
- **After that** you can always attack outside the realm (clash 7). You are free if your captor is beaten, or by betrayal once you are stronger.

**Not again and again (choice 3C).** Without a limit, when every prisoner was executed, someone died twice in 8% of 4-player matches and 78% of 16-player ones.

- **Executed at most once a match, and safe from capture until you have held land for 5 minutes (recommended).** A second captor can still ransom you or hold you.
- Only the 5 minutes. Simpler, but the figures above apply.
- The same captor can't execute you twice. A group could still take turns.

### What the executed player sees

One card, until they press the button. The map stays live behind it.

> **Ash has fallen**
> Executed by Vee.
> You had no Capital, so no heir. Your 3 provinces went to Vee.
>
> **You are now Ash II, a Lord with no land.**
> You serve Vee. You have 300 troops.
> Attack land beside Vee's to win your first province.
>
> **[ Show me where ]**

With an heir: "**You are now Ash II.** Your realm was shared out: you keep 2 of 3 provinces." and **[ Continue ]**.

### Choices for Part 3

- **3A. When must you have the Capital?**
  - **When you are captured (recommended).** Nobody can hold you and have a friend knock down your Capital to erase your heir.
  - When you are executed. Closest to your words, but it invites that trick.
- **3B. The late-match fix:** the table above. Recommended: 3 minutes.
- **3C. Repeat executions:** above. Recommended: once a match.
- **3D. Can an heir lose the top spot?**
  - **Yes, but only under the Elected law (recommended).** You, or your council, chose it earlier and everyone could see it.
  - Never. The heir always leads. Safer, but then Elected has no point.
  - Yes, whenever the council has a say. More drama, but strong vassals would want you dead.
- **3E. Leaving and coming back:**
  - **Return as what you were (recommended).** An executed player returns as their landless new life. A prisoner who leaves loses their land, as anyone does today, and returns as a landless vassal of the captor.
  - Today's rule for everyone. Simple, but leaving becomes the best escape.

---

## Part 4: the dungeon (last)

**Your rule:** prisoners appear as their [ruler](2026-12-24-ruler-character.md) in a 3D dungeon in the captor's Capital, with a small live map in the top left. The captor can visit and talk.

- **Look only.** Everything in Parts 2 and 3 works without it, and the dungeon adds no rule, bonus or reward.
- **Prisoner:** opens in the cell. Tap the small map to make it full size, and again to go back. All their buttons work in both views.
- **Captor:** presses **Visit** on the prisoner's card. The trade menu works there too.
- **Talking:** the private prison chat, through Roblox's filtered chat, on screen and above heads. No voice.
- **One room for everyone.** A captor with no Capital uses the same room, called a guardhouse.
- **Phones:** the room loads only when opened, and Roblox's walking controls show only there.
- The room is a Blender kit, and uploading it needs its own yes.

**Choice 4A. Not falling behind while visiting:**

- **Visiting is a view, not a trip (recommended).** Your ruler stays where they are on the map. The small map stays live, attack alerts show on top, and one tap takes you back.
- Only while your ruler stands in the Capital. More realistic, but it pulls you off the front.
- Visits limited to 30 seconds. Safe, but it cuts off the negotiation.

---

## The awkward cases

| Case | What happens |
| --- | --- |
| Never built a Capital | Can be captured in battle as normal. Executed: no heir |
| Capital falls, ruler elsewhere | Choice 2A |
| Prisoner's Capital falls to someone else | That winner can only Vassalize. The prisoner serves them but stays held. Their heir is safe under 3A |
| Captor has no Capital | See Life as a prisoner |
| Captor loses the province holding a prisoner | The prisoner is free |
| Captor beaten, captured or executed | All their prisoners go free |
| Captor leaves | Prisoners go free. New lives serving them become independent, as vassals do today |
| Prisoner leaves or rejoins | Choice 3E. The captor gets nothing |
| Several prisoners | Allowed. Each pays and has their own clock |
| Several battles at once | A ruler can be in only one, so can be captured only once. A sent army fights on even if its ruler is captured elsewhere |
| A ruler's own realm | Can't capture each other. A betrayal is a normal battle, so capture applies. Betrayal still needs the ruler there |
| AI rulers and militia | Never capture, never captured |
| AI lords | Never leave home. Never captured |
| Match ends while someone is held | Nothing more happens. Results as today |

## Keeping it light

- **Attacker:** one extra button (lead or send).
- **Captor:** one card with Offer, Execute and Visit. Ignoring it is fine; it ends by itself.
- **Prisoner:** the same map and buttons, plus Accept or Refuse.
- **Law:** one choice, already set.

## Your choices

"Yes to all recommended for Part 1" is enough to start.

| | Question | Recommended |
| --- | --- | --- |
| 1A | Where +10% counts | Only where capture is possible |
| 1B | How many armies | One sent, plus yourself |
| 1C | Marching speed | 15, slower than riding. Replaced: led 25, sent 12.5 |
| 1D | Riding vassals bring troops | No |
| 2A | Capital falls without its ruler there | Vassalize only |
| 2B | Whose rank sets prisoner gold | The prisoner's |
| 2C | What the marshal can do | Defend, recruit, build and repair in one province |
| 3A | When you need the Capital | When captured |
| 3B | Late-match fix | Land counts toward winning after 3 minutes |
| 3C | Repeat executions | Once a match |
| 3D | Heir can lose the top spot | Only under Elected |
| 3E | Leaving and coming back | Return as what you were |
| 4A | Visiting | A view, not a trip |

And the ten [clashes](#where-your-rules-clash).

**Suggested numbers, all in one place**

- **Part 1:** size groups at 150, 400 and 800; at most 5 riding vassals; smallest sent army 50, so nobody spams tiny attacks.
- **Part 2:** the capture formula; 15 seconds to choose at a Capital; execute after 1 minute and one offer; offers last 30 seconds; the fair ransoms; prisoner gold of 2, 4, 6 and 10; 5 minutes safe afterwards.
- **Part 3:** 25 loyalty and 5 minutes without captures for an executioner; Prestige halved for an heir; a quarter of troops lost under Eldest takes all; 60 seconds for vassals to walk away; law changes every 5 minutes; 30-second elections; 300 troops and 100 gold for a new life.

## One player's story

Ash is a Lord with 3 provinces, no Capital and no vassals. This follows the recommended choices.

1. **11:00.** Ash has 240 troops. He leads 200 at Vee's Stoneford, guessing it is lightly held. Vee is there with 320.
2. **11:50.** He loses about 75 men. He was outnumbered 320 to 200, so the capture chance was 41%, and he is caught. His 125 survivors join the 40 at home: 165 troops with his marshal.
3. **12:10.** Vee asks for Riverholt and 50 gold. The bar says Steep. Ash refuses. In the chat he offers 30 gold.
4. **12:50.** Vee asks for 30 gold and 30 troops: Fair. Ash gambles that she won't risk her lords' loyalty, and refuses.
5. **13:10.** Vee executes him. Ash had no Capital and no council, so his 3 provinces are hers. Everyone reads that they count toward winning at 16:10. She gets no gold, her lords grumble, and she can't capture anyone until 18:10.
6. **13:10.** Ash sees his card: a Lord with no land, serving Vee, with 300 troops. He presses **Show me where**.
7. **13:20.** He marches on empty Ironlea beside Vee's land. As her only vassal he fights at +10%: a 79% chance. He wins and keeps about 240 troops.
8. **13:40.** He holds land again. He spends his 100 gold on a Farm and troops. He can't be captured until 18:40, and can't be executed again this match.
9. **By 17:00** he has taken two more provinces. Then Rook takes Vee's Capital and picks Vassalize. Vee's vassals go free, as today. Ash is independent with 3 provinces, 13 minutes from the end.

**Had he built a Capital,** step 5 would be: he becomes Ash II, keeps the Capital and one of his other two provinces, and a relative runs the third as his AI lord. Vee gets nothing but a weaker neighbour.

## Build order

Each step leaves a working game. After each: re-measure the balance, test in Studio with several players, then Cody tries it before the next.

1. **Sent armies.** The rule, the lead-or-send button and the march home, using today's rider figure and banner.
2. **Army models**, once the soldier model is approved for upload. Measured on a phone.
3. **Leading:** +10% and riding vassals. Held back until step 4 is ready, so the bonus never exists without its risk.
4. **Capture and holding:** the roll, the marshal, 5 minutes, prisoner gold, rescue.
5. **The trade menu and prison chat.**
6. **Vassalize or Capture** when a Capital falls.
7. **Execution without a Capital:** new life, the 3-minute wait, once a match, the card.
8. **Heirs and laws.** Execution stays switched off until both 7 and 8 work.
9. **The dungeon.**

## Built for later

- **Lobby:** a host could switch capture or execution off. One setting each, if wanted.
- **AI:** AI rulers sit out for now. The rules don't assume a captor is a player, so that can change.
- **3D world:** the dungeon is the first small room players walk in. It tests the live corner map that visiting provinces and events will need.
- **Other maps:** every number is a share, a ratio or a time. None assumes 32 provinces.

## How sure are the numbers

- **Battle odds and capture chances:** solid. They use the game's own formula.
- **Marching times:** worked out from the map's straight lines between provinces, as the game does.
- **Match simulation:** a comparison, not a prediction. Its players grab the best-looking target, don't team up, never make alliances and don't react to warnings. I assumed 6 in 10 would want a Capital. It leaves out ransoms, regions and appointed AI lords. For 2 players it holds less land at 10 minutes (3.6 provinces each) than the earlier simulator (5.2).
- **Rare events are few:** the late no-council counts are 7 or 8 cases per group size, so read them as "roughly".
- **Not measured:** phones, real bargaining, and whether 5 minutes as a prisoner is fun. Those need real players.
