# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## One mod.cfg, only source of truth for mod. Sections:
## [code][mod][/code] = who/what. [code]entry[/code] = .sgd/.elf file next to it, runs in sandbox ([SandboxMods]).
## [code][load][/code] = dependencies, provides, requires, replaces.
## [code][config][/code] = settings w/ default values, player sets them in [ModsOptionsMenu].
## [code][patch <kind> <id>][/code] = field patches.
## [code][asset <res path>][/code] = file= swaps that asset.
## [code][new <kind> <name>][/code] = new item/quest/profile: based_on = id it copies + own fields.
## [code][spawn <level id> <node name>][/code] = scene = entity id put in level, parent = node path, rest = its fields.
## [code][limits][/code] = SANDBOX_LIMIT_KEYS, can only lower sandbox ceilings.
## Optional SCRIPT_FILE next to it = [ModMain].
# tool ∵ ModLoader (tool) uses it
@tool
class_name ModManifest
extends RefCounted

const FILE_NAME: String = "mod.cfg"
const SCRIPT_FILE: String = "mod_main.gd"
## Strictest target (Thunderstore) rules ∴ converting never loses data.
const NAME_PATTERN: String = "^[a-z0-9_]+$"
const VERSION_PATTERN: String = "^(\\d+)\\.(\\d+)\\.(\\d+)$"
const ENGINE_PATTERN: String = "^\\d+\\.\\d+$"
const DESCRIPTION_MAX_LENGTH: int = 250
const PATCH_SECTION_PREFIX: String = "patch "
const ASSET_SECTION_PREFIX: String = "asset "
const NEW_SECTION_PREFIX: String = "new "
const SPAWN_SECTION_PREFIX: String = "spawn "
const CORE_NAMESPACE: String = "core"
## Each lowers project setting sandbox/mods/limits/<key>.
const SANDBOX_LIMIT_KEYS: PackedStringArray = ["execution_timeout", "memory_max", "allocations_max", "references_max", "coroutines_max"]
## Makes ConfigFile build objects/load files ∴ could run code. General mod.cfg w/ it is rejected.
const FORBIDDEN_GENERAL_TEXT: PackedStringArray = ["Object(", "Resource(", "ExtResource(", "SubResource("]

static var _name_regex: RegEx = RegEx.create_from_string(NAME_PATTERN)
static var _version_regex: RegEx = RegEx.create_from_string(VERSION_PATTERN)
static var _engine_regex: RegEx = RegEx.create_from_string(ENGINE_PATTERN)
static var _dependency_regex: RegEx = RegEx.create_from_string("^([a-z0-9_]+)/([a-z0-9_]+)@(\\d+\\.\\d+\\.\\d+)$")

## [code]namespace[/code] in mod.cfg: author/group, core mods = CORE_NAMESPACE.
var mod_namespace: String
## Prefix of its content ids ([code]base:bread[/code]) ∴ unique over all mods.
var id: String
var version: String
var description: String
## Godot [code]<major>.<minor>[/code] mod was made w/. Code mods need same as game
## ∵ scenes + resources of other versions may not parse. ∅ needed for data mods.
var engine: String
var dependency_ids: Array[String] = []
## Dependency mod id > min version.
var dependency_versions: Dictionary[String, String] = {}
## Capability names, e.g. [code]sanity[/code]. Other mods can require them.
var provides: Array[String] = []
## Capability names, mod is skipped when ∅ loaded mod provides one.
var requires: Array[String] = []
## Mod ids it stands in for: those are skipped, dependencies on them load this one +
## its files answer to their content ids w/ same file name (core_wisp:wisp > my_mod:wisp).
var replaces: Array[String] = []
## Ends w/ "/". Zip mods: where files are once mounted.
var folder: String
## "" for mod in folder.
var zip_path: String = ""
## Relative to folder, ∅ for mod in folder. Needed ∵ DirAccess does not see packs mounted at runtime.
var zip_files: PackedStringArray = []
## From player, not part of game: conflicts warn instead of error.
var is_general: bool = false
## Only mod.cfg + raw assets ∴ ∅ code runs.
var is_data: bool = false
## File in mod folder, see [SandboxMods]. "" = none.
var entry: String = ""
## Raw assets + entry ∴ code can only reach what sandbox hands it.
var is_sandboxed: bool = false
var config: ConfigFile


## Null + error for every problem ∴ mod is skipped, never half loaded.
## is_from_player = always general, whatever folder/namespace it claims.
static func load_from_folder(folder_path: String, is_from_player: bool = false) -> ModManifest:
	var path: String = folder_path.trim_suffix("/") + "/" + FILE_NAME
	if not FileAccess.file_exists(path):
		Log.error("%s: missing" % path)
		return null
	return load_from_text(FileAccess.get_file_as_string(path), folder_path, is_from_player)


## load_from_folder w/ mod.cfg text already read (zip).
static func load_from_text(cfg_text: String, folder_path: String, is_from_player: bool = false) -> ModManifest:
	var manifest: ModManifest = ModManifest.new()
	manifest.folder = folder_path.trim_suffix("/") + "/"
	var path: String = manifest.folder + FILE_NAME
	manifest.is_general = is_from_player or not manifest.folder.begins_with(ModLoader.CORE_MODS_DIR)
	# before parse ∵ parse itself builds objects
	if manifest.is_general:
		for forbidden: String in FORBIDDEN_GENERAL_TEXT:
			if cfg_text.contains(forbidden):
				Log.error("%s: \"%s\" not allowed in mod of player, it can run code" % [path, forbidden])
				return null
	manifest.config = ConfigFile.new()
	if manifest.config.parse(cfg_text) != OK:
		Log.error("%s: not valid cfg" % path)
		return null
	_read_mod_section(manifest)
	# every check runs ∴ modder sees all problems at once
	var problems: PackedStringArray = _find_mod_section_problems(manifest)
	problems.append_array(_find_sandbox_problems(manifest))
	problems.append_array(_read_load_section(manifest))
	for problem: String in problems:
		Log.error("%s: %s" % [path, problem])
	return manifest if problems.is_empty() else null


## Both semver.
static func is_version_at_least(version: String, minimum: String) -> bool:
	var have: RegExMatch = _version_regex.search(version)
	var need: RegExMatch = _version_regex.search(minimum)
	for part: int in [1, 2, 3]:
		if have.get_string(part).to_int() != need.get_string(part).to_int():
			return have.get_string(part).to_int() > need.get_string(part).to_int()
	return true


## [code]<major>.<minor>[/code], see [member engine].
static func get_running_engine() -> String:
	var info: Dictionary = Engine.get_version_info()
	return "%d.%d" % [info["major"], info["minor"]]


static func _read_mod_section(manifest: ModManifest) -> void:
	manifest.mod_namespace = manifest.config.get_value("mod", "namespace", "")
	manifest.id = manifest.config.get_value("mod", "id", "")
	manifest.version = manifest.config.get_value("mod", "version", "")
	manifest.description = manifest.config.get_value("mod", "description", "")
	manifest.engine = manifest.config.get_value("mod", "engine", "")
	manifest.entry = manifest.config.get_value("mod", "entry", "")


static func _find_mod_section_problems(manifest: ModManifest) -> PackedStringArray:
	var problems: PackedStringArray = []
	for field: String in ["namespace", "id"]:
		var value: String = manifest.config.get_value("mod", field, "")
		if not _name_regex.search(value):
			problems.append("%s \"%s\" must match %s" % [field, value, NAME_PATTERN])
	if manifest.is_general and manifest.mod_namespace == CORE_NAMESPACE:
		problems.append("namespace \"%s\" is only for mods inside the game" % CORE_NAMESPACE)
	# ∴ 2 mods never write same files
	var folder_parts: PackedStringArray = manifest.folder.trim_suffix("/").split("/")
	if folder_parts.size() < 2 or folder_parts[-1] != manifest.id or folder_parts[-2] != manifest.mod_namespace:
		problems.append("folder must be <namespace>/<id>/ = %s/%s/" % [manifest.mod_namespace, manifest.id])
	if manifest.description.length() > DESCRIPTION_MAX_LENGTH:
		problems.append("description over %d characters" % DESCRIPTION_MAX_LENGTH)
	if not _version_regex.search(manifest.version):
		problems.append("version \"%s\" must be semver like 1.0.0" % manifest.version)
	if manifest.engine != "" and not _engine_regex.search(manifest.engine):
		problems.append("engine \"%s\" must be <major>.<minor> like 4.7" % manifest.engine)
	return problems


static func _find_sandbox_problems(manifest: ModManifest) -> PackedStringArray:
	var problems: PackedStringArray = []
	if manifest.entry != "" and (manifest.entry.get_file() != manifest.entry or manifest.entry.get_extension() not in ["sgd", "elf"]):
		problems.append("entry \"%s\" must be a .sgd/.elf file name in mod folder" % manifest.entry)
	# SgdModLoader refuses ids that are no identifier
	if manifest.entry != "" and not manifest.id.is_valid_ascii_identifier():
		problems.append("id \"%s\" of sandboxed mod cant start w/ a number" % manifest.id)
	if manifest.config.has_section("limits"):
		for key: String in manifest.config.get_section_keys("limits"):
			if key not in SANDBOX_LIMIT_KEYS:
				problems.append("[limits] %s unknown, keys: %s" % [key, SANDBOX_LIMIT_KEYS])
	return problems


# returns what is malformed
static func _read_load_section(manifest: ModManifest) -> PackedStringArray:
	var problems: PackedStringArray = []
	for dependency: String in manifest.config.get_value("load", "dependencies", PackedStringArray()):
		var found: RegExMatch = _dependency_regex.search(dependency)
		if not found:
			problems.append("dependency \"%s\" must be <namespace>/<id>@<version>" % dependency)
			continue
		manifest.dependency_ids.append(found.get_string(2))
		manifest.dependency_versions[found.get_string(2)] = found.get_string(3)
	for field: String in ["provides", "requires", "replaces"]:
		var names: Array[String] = manifest.get(field)
		for name: String in manifest.config.get_value("load", field, PackedStringArray()):
			if not _name_regex.search(name):
				problems.append("%s \"%s\" must match %s" % [field, name, NAME_PATTERN])
			names.append(name)
	return problems


## Key of mod in [GeneralMods] enabled file.
func get_key() -> String:
	return "%s/%s" % [mod_namespace, id]


## "" when mod has none.
func get_script_path() -> String:
	if is_data:
		return ""
	# ResourceLoader ∵ export turns .gd into .gdc + .remap, FileAccess would miss it
	return folder + SCRIPT_FILE if ResourceLoader.exists(folder + SCRIPT_FILE) else ""


func get_sections_starting_with(prefix: String) -> PackedStringArray:
	return PackedStringArray(Array(config.get_sections()).filter(func(section: String) -> bool: return section.begins_with(prefix)))


## Null when mod has no such setting.
func get_config_default(key: String) -> Variant:
	return config.get_value("config", key, null)


## Thunderstore manifest.json fields, see [method DebugCommands.export_mod].
func to_thunderstore_manifest() -> Dictionary:
	var dependencies: PackedStringArray = PackedStringArray()
	for dependency: String in config.get_value("load", "dependencies", PackedStringArray()):
		var found: RegExMatch = _dependency_regex.search(dependency)
		dependencies.append("%s-%s-%s" % [found.get_string(1), found.get_string(2), found.get_string(3)])
	return {
		"name": id,
		"version_number": version,
		"website_url": config.get_value("mod", "website", ""),
		"description": description,
		"dependencies": dependencies,
	}
