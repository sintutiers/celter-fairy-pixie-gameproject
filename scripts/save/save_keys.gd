# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Every key code writes into save. Facts are global, level flags /level.
## ⚠ Renaming one breaks saves that already hold it ∴ bump [constant GameState.SAVE_VERSION] + migrate.
## Facts dialogue writes itself ([code]choice.helped_teto[/code]) are checked by [method ContentChecks.check_dialogue_files].
# tool ∵ Journal + ExplanationZone use it in editor inspector
@tool
class_name SaveKeys
extends RefCounted

## For ids inside keys ([code]persistent_id[/code], journal group).
const ID_PATTERN: String = "^[a-z0-9_]+$"

static var _id_regex: RegEx = RegEx.create_from_string(ID_PATTERN)

#region Facts
## + full quest id, value = stage.
const QUEST_FACT_PREFIX: String = "quest."
## + npc.
const OPINION_FACT_PREFIX: String = "opinion."
## + npc, what npc owes player.
const FAVOR_FACT_PREFIX: String = "favor."
## + npc, what player owes npc.
const DEBT_FACT_PREFIX: String = "debt."
## + part of player that was traded away, see [LostPartsComponent].
const LOST_FACT_PREFIX: String = "lost."
## Running spills water while set, see [LostPartsComponent].
const LOST_HAND_FACT: String = LOST_FACT_PREFIX + "hand"
## Something else holds water for player ∴ lost hand spills ∅.
const BARK_CARRIES_FACT: String = "bark.carries"
## Player picked up [PlayerBook], it doesnt open before.
const BOOK_FACT: String = "book.found"
## Unlocks mirror tab, see [PlayerBook].
const MIRROR_FACT: String = "mirror.found"
## Unlocks real journal tab, see [PlayerBook].
const REAL_JOURNAL_FACT: String = "real_journal.found"
## + key, times one-off reward/limited trade was used, see [method PlayerApi.can_use].
const USES_FACT_PREFIX: String = "uses."
## % npc, goes after USES_FACT_PREFIX.
const TRADES_USE_KEY: String = "%s.trades"
## + mod id + ":" + entry id, set = entry read.
const JOURNAL_FACT_PREFIX: String = "journal."
## % [HintZone] label w/ _ for spaces.
const HINT_DONE_FACT: String = "hint.%s_done"
## % persistent_id of [ExplanationZone], times popup opened by itself.
const AUTO_OPENS_FACT: String = "explanation.%s_auto_opens"
## % task quest id, see [ShrinkingSanctuary].
const SANCTUARY_REGROWN_FACT: String = "sanctuary.%s_regrown"
## See [method PlayerApi.get_fun_value].
const FUN_VALUE_FACT: String = "fun_value.roll"
## Times player woke up again, see [SanityZeroRule].
const SANITY_ZERO_TIMES_FACT: String = "sanity_zero.times"
## Rule picked by stone, see [SanityZeroRule].
const SANITY_ZERO_RULE_FACT: String = "sanity_zero.rule"
#endregion

#region Level flags
## + persistent_id of [InteractableThing] used + freed for good.
const THING_FINISHED_FLAG_PREFIX: String = "thing."
## + persistent_id of [SanityArea] whose first entry is used. Old class name stays ∵ changing it breaks saves.
const SANCTUARY_ENTERED_FLAG_PREFIX: String = "sanctuary."
#endregion


static func is_valid_id(id: String) -> bool:
	return _id_regex.search(id) != null
