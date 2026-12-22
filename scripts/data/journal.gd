# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Journal entries: 1 markdown file /entry anywhere under JOURNAL_FOLDER of mod. Id = file name, unique /mod.
## Read = fact [code]journal.<mod>:<id>[/code], any value counts (old saves hold text).
## File = frontmatter w/ group, [code]# title[/code], pages split by PAGE_BREAK:
## pages split by line PAGE_BREAK:
## [codeblock]
## ---
## group: movement
## ---
## # CROUCH:
## hold Ctrl
## [/codeblock]
## Link to other entry: [code][title](id)[/code], other mod [code](mod:id)[/code], see get_journal_fact_key_from_link.
##
## File = true journal. Player sees less of it:
## [codeblock]
## > [!lore] only in true journal
## > hidden lore, every line of block starts w/ >
## Iron {burns|soothes} them.
## [/codeblock]
## [code]{true|memory}[/code] = spot memories get wrong: [ExplanationPanel] shows left side, [JournalBook] right side at low sanity.
# tool ∵ ExplanationZone (tool) uses it in editor inspector
@tool
class_name Journal
extends RefCounted

## Whole line.
const PAGE_BREAK: String = "---"
## Entry w/o group, content check reports it.
const UNGROUPED: String = "other"
## First line of file opens frontmatter, next one closes it.
const FRONTMATTER_FENCE: String = "---"
## Torn pages of last humans: only in real journal, never in memories.
const PAGES_GROUP: String = "pages"
## ⚠ Exported via include_filter in export_presets.cfg.
const JOURNAL_FOLDER: String = "journal/"
## Starts lore block = it + following lines that start w/ ">". Lowercase.
const LORE_CALLOUT: String = "> [!lore]"
## Group 1 = true side, 2 = memory side.
const MEMORY_MARKER_PATTERN: String = "\\{([^{}|\\n]*)\\|([^{}|\\n]*)\\}"
# plain words only ∴ links, code + markdown symbols stay intact
const _DISTORTABLE_WORD_PATTERN: String = "^[A-Za-z]{4,}[.,!?;:]?$"

# mod id > entry id > file path
static var _file_paths_by_mod: Dictionary[String, Dictionary] = {}


## Whole entry w/ lore.
static func get_true_text(journal_text: String) -> String:
	return _resolve_memory_markers(journal_text, false)


## What player reads where it is written: true side, ∅ lore.
static func get_written_text(journal_text: String) -> String:
	return _remove_lore(get_true_text(journal_text))


## What player remembers, ∅ lore. is_lying = memory side.
## distortion = chance /word (0 to 1) that its letters get shuffled, same seed_key = same result.
static func get_memory_text(journal_text: String, seed_key: String, is_lying: bool, distortion: float) -> String:
	var memory_text: String = _remove_lore(_resolve_memory_markers(journal_text, is_lying))
	if distortion <= 0.0:
		return memory_text
	return _distort_words(memory_text, hash(seed_key), distortion)


## UNGROUPED when missing.
static func get_group(fact_key: String) -> String:
	var path: String = get_journal_file_path(fact_key)
	if path == "":
		return UNGROUPED
	return get_frontmatter(FileAccess.get_file_as_string(path)).get("group", UNGROUPED)


## [code]key: value[/code] lines, ∅ when file_text has none.
static func get_frontmatter(file_text: String) -> Dictionary[String, String]:
	var frontmatter: Dictionary[String, String] = {}
	var lines: PackedStringArray = file_text.split("\n")
	for line: String in lines.slice(1, maxi(_find_frontmatter_end(lines), 1)):
		if ":" in line:
			frontmatter[line.get_slice(":", 0).strip_edges()] = line.split(":", true, 1)[1].strip_edges()
	return frontmatter


static func remove_frontmatter(file_text: String) -> String:
	var lines: PackedStringArray = file_text.split("\n")
	var end: int = _find_frontmatter_end(lines)
	return "\n".join(lines.slice(end + 1)).strip_edges(true, false) if end > 0 else file_text


## Ends w/ "/".
static func get_journal_directory(mod_id: String = ModLoader.DEFAULT_NAMESPACE) -> String:
	return ModLoader.get_mod_folder(mod_id) + JOURNAL_FOLDER


## See PAGES_GROUP.
static func is_page(fact_key: String) -> bool:
	return get_group(fact_key) == PAGES_GROUP


## "" when no such entry.
static func get_journal_file_path(fact_key: String) -> String:
	var full_id: String = _get_full_entry_id(fact_key)
	return _get_file_paths(full_id.get_slice(":", 0)).get(full_id.get_slice(":", 1), "")


## W/o frontmatter. "" + error when missing/empty.
static func load_journal_text(fact_key: String) -> String:
	var path: String = get_journal_file_path(fact_key)
	if path == "":
		Log.error("no journal entry for %s in %s" % [fact_key, get_journal_directory(_get_full_entry_id(fact_key).get_slice(":", 0))])
		return ""
	var journal_text: String = remove_frontmatter(FileAccess.get_file_as_string(path))
	if journal_text == "":
		Log.error("journal entry %s is empty (%s)" % [path, error_string(FileAccess.get_open_error())])
	elif not journal_text.begins_with("# "):
		Log.error("journal entry %s must start w/ \"# title\" after frontmatter" % path)
	return journal_text


## Link target ([code]id[/code] = base game, [code]mod:id[/code]) > fact key.
static func get_journal_fact_key_from_link(link: String) -> String:
	return SaveKeys.JOURNAL_FACT_PREFIX + ModLoader.get_full_content_id(link)


## Opposite of get_journal_fact_key_from_link, base game entries stay bare.
static func get_journal_link(fact_key: String) -> String:
	var full_id: String = _get_full_entry_id(fact_key)
	return full_id.get_slice(":", 1) if full_id.begins_with(ModLoader.DEFAULT_NAMESPACE + ":") else full_id


# "<mod>:<id>"
static func _get_full_entry_id(fact_key: String) -> String:
	return ModLoader.get_full_content_id(fact_key.trim_prefix(SaveKeys.JOURNAL_FACT_PREFIX))


# line index, -1 = ∅ frontmatter
static func _find_frontmatter_end(lines: PackedStringArray) -> int:
	if lines.is_empty() or lines[0].strip_edges() != FRONTMATTER_FENCE:
		return -1
	for index: int in range(1, lines.size()):
		if lines[index].strip_edges() == FRONTMATTER_FENCE:
			return index
	return -1


# same id twice = error, first stays
static func _get_file_paths(mod_id: String) -> Dictionary[String, String]:
	if _file_paths_by_mod.has(mod_id) and not Engine.is_editor_hint():
		return _file_paths_by_mod[mod_id]
	var paths: Dictionary[String, String] = {}
	for path: String in _find_markdown_files(get_journal_directory(mod_id)):
		var id: String = path.get_file().get_basename()
		if paths.has(id):
			Log.error("journal entry id \"%s\" twice in mod %s: %s + %s, ids must be unique /mod" % [id, mod_id, paths[id], path])
			continue
		paths[id] = path
	_file_paths_by_mod[mod_id] = paths
	return paths


# own walk ∵ tool script, ContentChecks is not
static func _find_markdown_files(directory: String) -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	for folder: String in DirAccess.get_directories_at(directory):
		paths.append_array(_find_markdown_files(directory.path_join(folder)))
	for file: String in DirAccess.get_files_at(directory):
		if file.get_extension() == "md":
			paths.append(directory.path_join(file))
	return paths


## W/o "# " + trailing ":" ∵ sign texts start w/ "WALL JUMP:".
static func get_title(journal_text: String) -> String:
	return journal_text.get_slice("\n", 0).trim_prefix("#").strip_edges().trim_suffix(":")


## Text after title. Empty pages (lore only) are left out, always >= 1 page.
static func get_pages(journal_text: String) -> PackedStringArray:
	var body: String = journal_text.substr(journal_text.get_slice("\n", 0).length() + 1)
	var pages: PackedStringArray = PackedStringArray()
	for page: String in ("\n" + body + "\n").split("\n%s\n" % PAGE_BREAK):
		if page.strip_edges() != "":
			pages.append(page.strip_edges())
	if pages.is_empty():
		pages.append("")
	return pages


## Fact key > text of every read entry, in read order. Entry w/o file is left out + logged.
static func find_journal_entries(facts: Dictionary[String, Variant]) -> Dictionary[String, String]:
	var entries: Dictionary[String, String] = {}
	for key: String in facts:
		if not key.begins_with(SaveKeys.JOURNAL_FACT_PREFIX):
			continue
		var journal_text: String = load_journal_text(key)
		if journal_text != "":
			entries[key] = journal_text
	return entries


static func _resolve_memory_markers(journal_text: String, shows_memory_side: bool) -> String:
	var marker: RegEx = RegEx.create_from_string(MEMORY_MARKER_PATTERN)
	return marker.sub(journal_text, "$2" if shows_memory_side else "$1", true)


static func _remove_lore(journal_text: String) -> String:
	var kept: PackedStringArray = PackedStringArray()
	var is_in_lore: bool = false
	for line: String in journal_text.split("\n"):
		if line.begins_with(LORE_CALLOUT):
			is_in_lore = true
			continue
		if is_in_lore and line.begins_with(">"):
			continue
		is_in_lore = false
		kept.append(line)
	return "\n".join(kept)


# rng runs for every token ∴ which words shuffle only depends on seed + text
static func _distort_words(journal_text: String, seed_value: int, chance: float) -> String:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var word: RegEx = RegEx.create_from_string(_DISTORTABLE_WORD_PATTERN)
	var lines: PackedStringArray = journal_text.split("\n")
	for line_index: int in lines.size():
		var tokens: PackedStringArray = lines[line_index].split(" ")
		for token_index: int in tokens.size():
			if rng.randf() < chance and word.search(tokens[token_index]):
				tokens[token_index] = _shuffle_inner_letters(tokens[token_index], rng)
		lines[line_index] = " ".join(tokens)
	return "\n".join(lines)


# first + last letter stay ∴ word stays readable
# ∅ Array.shuffle ∵ it uses global rng
static func _shuffle_inner_letters(token: String, rng: RandomNumberGenerator) -> String:
	var word_length: int = token.length() - 1 if token.right(1) in ".,!?;:" else token.length()
	var inner: PackedStringArray = token.substr(1, word_length - 2).split("")
	for index: int in range(inner.size() - 1, 0, -1):
		var swap_index: int = rng.randi_range(0, index)
		var held: String = inner[index]
		inner[index] = inner[swap_index]
		inner[swap_index] = held
	return token[0] + "".join(inner) + token.substr(word_length - 1)
