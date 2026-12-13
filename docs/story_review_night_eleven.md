# Night Eleven story review · 2026-12-12

A read of every node in `godot/data/night_eleven.json` (43 nodes, all branches), checked against the v0.1 browser build and the 27,000-run replay.

## Verdict

The writing is strong. The voices are distinct, the grief is handled with restraint, and the central turn lands: Isa believes she cast off early and left Matti, and the dream shows that Matti chose to stay and threw her stern line himself. The stat voices add a good second layer of subtext. Most of the problems are continuity slips between branches, plus a few setups that the slice never pays off.

## Fixed now (text only, replay still matches)

| # | Where | Problem | Fix |
| --- | --- | --- | --- |
| 1 | June on the path, "Tell your mum, and I'll sit with you." | June said "Forget I asked," but the game still treated Delphine as told. Later Delphine said "I'm glad you told me" to an Isa who never told her. | June now agrees to tell her mother herself. Delphine has red eyes at the net shed ("She said you made her."), and at the watch she says "I'm glad she told me. I'm glad you made her." |
| 2 | Pim | Pim is Isa's younger brother, but the story only says so in one stat voice that most players never see. | The text now names him as your brother in June's line ("Your Pim") and in his own scene. |
| 3 | Comfort at Tomas's bedside | If Isa told Tomas "We're all right here. Rest," the dream loudspeaker played Bram's words instead, and Tomas credited Bram. | The loudspeaker now plays Isa's own words, and Tomas says "somebody on the loudspeakers". Bram's version stays for every other path. |
| 4 | Morning, Tomas awake | "He heard the bread, and came" was offered even when nobody ever gave him the bread message. | If Isa never learned the code, the line is "he asked for you, and came." |
| 5 | Morning after keeping watch | The scene had no text at all, only "Sit down by the fire." | Added a short paragraph: daylight, the sleepers sleep on, and June takes half your bread. |
| 6 | Rafa's offer | "I'll call you either way, if you leave that page alone" contradicted itself. | "Either way, leave that page alone and I'll sit up and call you tonight." |
| 7 | June's nights | A voice said Delphine should have been told "three nights ago", but June can only have gone in for two. | Changed to "two nights ago". |

Check: Godot 4.8 headless replay of all 27,000 runs against the v0.2 baseline. Endings, step counts, spends and final state matched in every run. Only the transcript hashes changed, since every run passes June's changed line. That output was saved as the v0.3 baseline, and the replay then matched 27,000 of 27,000 runs with 0 engine errors.

## Bigger changes for Riley to choose

Riley chose all the text-only upgrades on 2026-12-12. B, C, D (text version), E and G are applied, and the baseline is now v0.4 (27,000 runs match v0.3 in everything except transcript hashes). A and F change the rules, so they stay open.

Applied lines: a fire beat that introduces Pim and the vow; the five camp rules chalked on the shed door at the bedside evening; Pim's fever breaking in Turning Hours; Ilse waking from the white ship and asking when it comes in; Rafa meeting your eyes at the morning fire after you hear Matti; a closing line in What Did He Say?.

**A. About half the runs never reach the dream. (Applied 2026-12-12, baseline v0.5: tea at bond 3, or 2 after the promise. Ending rates moved from turning 72.6% / aloud 8.9% / asked 13.7% / whatsaid 3.6% / sleeper 1.2% to 67.9% / 10.7% / 16.1% / 4.0% / 1.5%.)** Delphine gives the tea only when your bond with her is 4 or more (3 if you promised her message). About 45% of automated runs reach 10 p.m. without tea, and both of your own playthroughs ended at Turning Hours. The dream holds most of the slice's best writing. One option is to lower the tea threshold by one point. That changes the rules and the ending rates, so it needs a new baseline. It does not touch Spirit.

**B. The vow and the camp's rules are never shown in the story.** "Find out why Matti stayed" appears only on the character sheet and at the final roll. The morning scene cites "Rule 5" of rules nobody has seen. One fix: Isa swears the vow at the fire in one line, and the net shed wall gets the camp's rules in chalk, numbered 1 to 5 (tea, hold a hand, a caller at first light, board at 2:40 to wake, the dream takes people who carry something unsaid). The board would also teach the rules and work as a 3D prop. Text only.

**C. Pim deserves more.** He is Isa's brother, he is feverish, and Isa leaves him alone all evening. He saw the gangway from the deck. Ideas: a beat at the fire, and a line in the endings about how he is that morning. Text only.

**D. The white ship.** If Isa lies to Ilse that "a rescue ship is coming", Ilse boards a nameless white ship and wakes exactly as if Isa had told her the truth. Isa pays no cost for the lie. A text-only option: she wakes believing a ship is coming and asks Oskar when it docks. A rules option: the lie does not wake her.

**E. Rafa gets no payoff.** She carried out Matti's last request ("Don't tell the girl") and hid it for eleven days. If Isa hears Matti's words, a morning line could show Rafa at the fire seeing on Isa's face that she knows. Text only.

**F. Nobody can tell Bram to stop saying "rest easy". (Applied 2026-12-12 in days_12_14.json: a fourth choice at the Day 12 bedsides makes Bram the caller and has him read the tide times instead; paid off in the hall and at first light.)** A voice says someone should, and his words keep Tomas asleep, but no choice lets Isa do it. Adding one changes the rules, so it fits Night 12 better.

**G. The "What Did He Say?" ending doesn't answer its own title.** Add a closing line: if Isa heard Matti at the gangway, nobody else will ever know what he said; if she didn't, she'll wonder about it tonight. Text only.

## Character notes (for art and voice continuity)

- **Isa**: the pilot, young ("the girl" to Matti). She hasn't slept since the boat and is avoided and admired in equal measure. Her secret is that she cast off early. The truth is that Matti cast her off.
- **Pim**: Isa's brother, 12, feverish, collects shells. He calls June back every morning, saw the gangway from the deck, and saw Isa crying.
- **Delphine**: baker, Tomas's wife. Counts everything (bread, doses, hours). Sleeps a hand's width from Tomas. Private code with him: "the bread's burning" means come now.
- **June**: 15, Tomas and Delphine's daughter. Goes into the bakery dream every night and makes Pim promise to call her back.
- **Oskar**: mechanic, Ilse's husband, Teddy's father. Thinks in sums. Wants to sail Thursday.
- **Rafa Moss**: harbor clerk, keeper of the boarding list. Presses flowers in its blank pages. Crossed Matti off at his request and hasn't looked Isa in the eye since.
- **Bram Kessel**: 67, choir director, conducts with a spoon, dozes. Believes the sleepers hear everything, and he is right. That is why his "rest easy" is harmful.
- **Sleepers**: Tomas (bakery, with his dead father), Ilse (quay, searching for her sister Lena), Grace Okonjo (foot of the gangway, holding the children Matti gave his place to).
- **Matti Varga**: Isa's uncle. Bought two loaves at closing, asked Rafa to cross him off at 2:30, put Grace's children aboard in his place, and threw the Linnet's stern line himself.

## Decision audit on Tardis, 2026-12-12

Godot 4.8, v0.5, gamekit PR 1 at 2f47064. Ran `godot --headless --path godot -s res://tests/decision_audit.gd`. The audit uses replay.gd's exact seed and policy loop and counts both options appearing together before selection, once per run.

| Policy | Both options | Offer rate | Entered dream |
| --- | ---: | ---: | ---: |
| Random | 5,870 / 9,000 | 65.22% | 32.73% |
| Honest | 6,412 / 9,000 | 71.24% | 34.79% |
| Hider | 5,161 / 9,000 | 57.34% | 28.92% |
| All | 17,443 / 27,000 | 64.60% | 32.15% |

The earlier recorded v0.4 range was 52–58%. Hider still falls inside that range. In all, 9,557 runs lacked the choice. These seeded policies cannot predict human play. Hold balance changes for Riley's first playthrough.
