# How my Auto Tournament planner learns from losses

Card Chronicles · v1.66 · Adaptive DMG / Dodge

The short version is that I treat a failed floor as a small search problem. I keep the result of each attempt, score how close it was, and try another legal lineup when the evidence points away from the current one. I use a hand-written scoring policy with a rolling memory. I do not train a neural network or predict the game's RNG.

## What transfers between brackets

The same decision rules run in every bracket. The inputs are the current weekly pool, available supports, used cards, attacker cap, tag multipliers, modifier, draft, and the player's own leaderboard. Bracket rank controls the climb goal. I have no evidence that the bracket number itself makes enemies stronger, so I don't multiply stats by rank or assume bracket I needs a specific team.

I keep the active attempt and up to 20 completed attempts per account, week and bracket. The retry logic looks at the most recent sequence that ended on the current floor. Floor 529 cleared means the next opponent is on 530. An old loss on 529 is not evidence about 530.

## What I log

- The floor at entry and the last cleared floor, the failed wave and the number of enemies.
- The ordered attack and support IDs as a lineup key, plus the displayed pairs and relic.
- When the final battle snapshot matches the failed wave, the number of enemies defeated, total enemy HP remaining, and surviving names with their HP fractions.

I use the server's death record to confirm a loss. A timeout or hidden fight window is not a loss. Missing HP data stays unknown. It never counts as a near win.

## How I score a loss

Let K be defeated enemies divided by enemy count. Let H be the sum of remaining enemy HP divided by the sum of enemy maximum HP, with defeated enemies contributing zero to the numerator.

    attempt = 0.55 * K + 0.45 * (1 - H)
    lineup_quality = (best_attempt + mean_attempt) / 2

For each exact lineup I give a retry bonus of 65 points when quality is at least 0.75 and the lineup is still inside its retry budget. The default budget is one attempt. A wave of at least three enemies with at least 60% defeated can raise that to three total attempts. Otherwise the adjustment is 45 times quality minus 75 minus 18 times the attempt count. These are ranking points, not probabilities. A bonus only helps a lineup if the candidate generator still produces it.

For individual cards the outcome signal is 65% kill fraction and 35% HP removed. Its contribution is 35 times the difference between that card's mean result and 0.5. I also penalize repeated opener failures, repeated cards and the same unordered set of attackers. This discourages shuffling an ineffective team forever. A card can look strong just because it was paired with a good carry, so I treat card scores as weak evidence.

## How I choose the next team

1. Verify the next enemy wave against the last defeat, checking both the floor and every enemy ID in order. If verification fails, skip enemy-specific bonuses and use pool and outcome scores.
2. Rank legal attackers using weekly ATK and HP, tag bonuses, traits, ability ratings and recent results. Evaluate up to four opening carries, or one if the player pins an eligible card. Exclude Smoke Admiral and Kazuma.
3. For each lead, generate balanced, escort, guard, burst, pressure and sustain variants. After a loss, also try a one-card substitution. Look farther down the bench after every four setbacks. Respect reduced team sizes and available supports.
4. Prefer defense piercing into mitigation. Against dodge, try extra hits unless the enemy gains power from being hit. Against a dangerous opening, try a shield or fatal-hit protection. If the same enemy survives repeatedly, use its position and effects to increase the value of splash damage, burst or piercing.
5. Pair supports with their attacker. Witch of Envy usually goes on the carry. Turbo Granny is an alternative into an opening dodge. Double seven pairs with Raccoon, Guardian Of Secrets with Mysterious Elixir. Penalize redundant fatal-hit protection on attackers that already survive a fatal hit.
6. Pick the highest scoring candidate. A locked deck stays intact until it can be rebuilt. The planner never abandons a live run to change teams.

## Draft, relic and skill tree

- Only fill open milestones. Never reroll or remove an existing choice. Skip blocked offers, exhausted stacks and capped effects. Whetstone gives damage at an HP cost. Duelist Focus gives dodge at a damage cost. Favor dodge when the damage percentage exceeds four times the dodge percentage. Momentum, support coverage, modifiers and strong traits can change the ranking. Avoid sacrificing attacker slots.
- Traits replace each other. Rank known stat traits by damage percentage plus 0.55 times HP percentage. Prefer the chosen carry, then other eligible attackers. Replace a known trait only if neither stat decreases and at least one increases. Leave unknown existing traits alone.
- Default to Evolution. With at least two Sin-tag attackers use Wrath for its larger unconditional damage bonus. This is a damage preference, not a proven optimum for every matchup.
- Use five levels each in Damage, Crit, Lifesteal, HP and Dodge. HP opens the Dodge branch. Refund the free tournament tree only if stars went into Reduction and the deck is unlocked. Wait for the new state before spending stars.

## Example from floor 530

I used a real week 24, bracket I pool and the verified enemy order Hyuga Woman, Dragon Monarch, Pantera, Soul Warrior and Sin of Greed. The outcomes below are synthetic tests. They do not prove a live clear.

- Opening proposal was Shining One + Witch of Envy, Double seven + Raccoon, Guardian Of Secrets + Mysterious Elixir, Celeb 17 + Turbo Granny.
- Four kills out of five and 5% combined HP left gives 0.8675. In the replay it tried the same lineup twice more before switching.
- Zero kills and 90% HP left gives 0.045. In that replay it immediately changed the back line to Sovereign of Dawn, Gothic Idol and Magic Emperor. After sustained failures it also tested a different lead.

## What I would test in your macro

Store one row per attempt with the pool version, ordered enemy IDs, draft, stars, traits, attacker and support pairs, and the final HP snapshot. Compare a fixed-team baseline against the adaptive policy on the same waves. Track attempts per clear, clears within 10 attempts and the share of floors still stuck after 20. Include failures in the denominator. Hold out whole weeks when tuning weights so you can tell whether a rule transfers to a new pool.

The limitation I would tackle first is credit assignment. A strong result can come from RNG, a support change or a newly unlocked draft upgrade. A useful experiment is to change one pairing at a time and compare repeated attempts under the same buffs. My current planner sometimes changes multiple slots together and cannot isolate those effects.
