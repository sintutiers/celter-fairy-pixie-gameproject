# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Every key code writes into save, see [GameState]. Facts are global, level flags /level.
## ⚠ Renaming one breaks saves that already hold it ∴ bump [constant GameState.SAVE_VERSION] + migrate.
## Facts dialogue writes itself ([code]choice.helped_teto[/code]) live in .dialogue files,
## [method ContentChecks.check_dialogue_files] checks their shape.
# tool ∵ Journal + ExplanationZone use it in editor inspector
@tool
class_name SaveKeys
extends RefCounted

## Ids inside keys ([code]persistent_id[/code], journal group): lowercase a-z, 0-9 + _.
const ID_PATTERN: String = "^[a-z0-9_]+$"

static var _id_regex: RegEx = RegEx.create_from_string(ID_PATTERN)

#region Facts
## + full quest id, value = stage, see [method QuestData.get_stage_fact_key].
const QUEST_FACT_PREFIX: String = "quest."
## + npc, see [method PlayerApi.get_opinion].
const OPINION_FACT_PREFIX: String = "opinion."
## + npc, what npc owes player, see [method PlayerApi.get_favor_from].
const FAVOR_FACT_PREFIX: String = "favor."
## + npc, what player owes npc, see [method PlayerApi.get_debt_to].
const DEBT_FACT_PREFIX: String = "debt."
## Real journal (last humans) found, unlocks its tab in pause menu, see [GameMenuTabs].
const REAL_JOURNAL_FACT: String = "real_journal.found"
## + key, uses of one-off rewards + limited trades, see [method PlayerApi.can_use].
const USES_FACT_PREFIX: String = "uses."
## % npc, use key of repeatable trades, see [method PlayerApi.can_trade_with].
const TRADES_USE_KEY: String = "%s.trades"
## + mod id + ":" + entry id (file name), entry read, see [Journal].
const JOURNAL_FACT_PREFIX: String = "journal."
## % [HintZone] label w/ _ for spaces, player pressed its keys there once.
const HINT_DONE_FACT: String = "hint.%s_done"
## % explanation zone persistent_id, popups that opened by itself, see [ExplanationZone].
const AUTO_OPENS_FACT: String = "explanation.%s_auto_opens"
## % task quest id, regrows of [ShrinkingSanctuary].
const SANCTUARY_REGROWN_FACT: String = "sanctuary.%s_regrown"
## Hidden 1 to 100 roll, see [method PlayerApi.get_fun_value].
const FUN_VALUE_FACT: String = "fun_value.roll"
## Times player woke up again, see [SanityZeroRule].
const SANITY_ZERO_TIMES_FACT: String = "sanity_zero.times"
## Rule name picked by a stone, see [SanityZeroRule].
const SANITY_ZERO_RULE_FACT: String = "sanity_zero.rule"
#endregion

#region Level flags
## + persistent_id, [InteractableThing] used + freed for good.
const THING_FINISHED_FLAG_PREFIX: String = "thing."
## + persistent_id, [SanityArea] first entry used. Old class name stays ∵ changing it breaks saves.
const SANCTUARY_ENTERED_FLAG_PREFIX: String = "sanctuary."
#endregion


static func is_valid_id(id: String) -> bool:
	return _id_regex.search(id) != null
