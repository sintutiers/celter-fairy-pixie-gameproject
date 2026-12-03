# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## One mod.cfg, read + checked by [ModLoader]. Only source of truth for a mod:
## [code][mod][/code] = who/what, [code][load][/code] = dependencies, provides, requires, replaces,
## [code][patch <kind> <id>][/code] = field patches, [code][asset <res path>][/code] = file= swaps that asset,
## [code][config][/code] = settings w/ default values (player sets them in [ModsOptionsMenu]).
## [code][new <kind> <name>][/code] = new item/quest/profile: based_on = id it copies + own fields.
## [code][spawn <level id> <node name>][/code] = scene = entity id put in level, parent = node path, rest = its fields.
## Both work w/o files ∴ data mods add content too.
## Optional SCRIPT_FILE next to it = [ModMain] w/ code phases. [code]entry[/code] in [code][mod][/code] =
## .sgd/.elf file next to it, same phases in a sandbox ([SandboxMods]), mod w/ both runs both.
## [code][limits][/code] = SANDBOX_LIMIT_KEYS, can only lower sandbox ceilings.
## Converters to other formats (to_thunderstore_manifest) only read it, never write it.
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
## [code][limits][/code] keys SgdModLoader knows, each lowers project setting sandbox/mods/limits/<key>.
const SANDBOX_LIMIT_KEYS: PackedStringArray = ["execution_timeout", "memory_max", "allocations_max", "references_max", "coroutines_max"]
## Text that makes ConfigFile build objects/load files ∴ could run code. General mod.cfg w/ it = rejected.
const FORBIDDEN_GENERAL_TEXT: PackedStringArray = ["Object(", "Resource(", "ExtResource(", "SubResource("]

static var _name_regex: RegEx = RegEx.create_from_string(NAME_PATTERN)
static var _version_regex: RegEx = RegEx.create_from_string(VERSION_PATTERN)
static var _engine_regex: RegEx = RegEx.create_from_string(ENGINE_PATTERN)
static var _dependency_regex: RegEx = RegEx.create_from_string("^([a-z0-9_]+)/([a-z0-9_]+)@(\\d+\\.\\d+\\.\\d+)$")

## [code]namespace[/code] in mod.cfg: author/group, folder above mod folder. Core mods = CORE_NAMESPACE.
var mod_namespace: String
## Prefix of content ids it registers ([code]base:bread[/code]) ∴ unique over all mods.
var id: String
var version: String
var description: String
## [code]engine[/code] in [code][mod][/code]: Godot [code]<major>.<minor>[/code] mod was made w/.
## Code mods need it = game engine ([method get_running_engine]) ∵ scenes + resources of other
## Godot versions may not parse. Data mods are raw files ∴ ∅ needed.
var engine: String
## Mod ids that load first, from [code]"<namespace>/<id>@<min version>"[/code].
var dependency_ids: Array[String] = []
## Dependency mod id > min version.
var dependency_versions: Dictionary[String, String] = {}
## Capability names it gives, e.g. [code]sanity[/code]. Other mods can require them.
var provides: Array[String] = []
## Capability names some loaded mod must provide, else it is skipped.
var requires: Array[String] = []
## Mod ids it stands in for: those are skipped, dependencies on them load this one +
## its files answer to their content ids w/ same file name (core_wisp:wisp > my_mod:wisp).
var replaces: Array[String] = []
## Ends w/ "/". Zip mods: where files are once mounted.
var folder: String
## Zip mod came from/"" for mod in folder.
var zip_path: String = ""
## Every file of zip mod, relative to folder, also after mounting. ∅ = mod in folder.
## [ModLoader] lists content from it ∵ DirAccess does not see packs mounted at runtime.
var zip_files: PackedStringArray = []
## True for mods from player (not CORE_NAMESPACE): conflicts warn instead of error.
var is_general: bool = false
## Data mod: only mod.cfg + raw assets ∴ ∅ content folders, ∅ script, ∅ code runs.
var is_data: bool = false
## .sgd source/.elf file in mod folder, its code runs in a sandbox ([SandboxMods]). "" = none.
var entry: String = ""
## Only raw assets + entry ∴ its code can only reach what sandbox hands it, set by [GeneralMods].
var is_sandboxed: bool = false
var config: ConfigFile


## Reads folder/mod.cfg. Returns null + pushes error for every problem ∴ mod is skipped, never half loaded.
## is_from_player = from user://mods: always general, whatever folder/namespace it claims.
static func load_from_folder(folder_path: String, is_from_player: bool = false) -> ModManifest:
	var path: String = folder_path.trim_suffix("/") + "/" + FILE_NAME
	if not FileAccess.file_exists(path):
		Log.error("%s: missing" % path)
		return null
	return load_from_text(FileAccess.get_file_as_string(path), folder_path, is_from_player)


## Same as load_from_folder w/ mod.cfg text already read (zip). General mod (from player/not in
## CORE_MODS_DIR) text is checked for FORBIDDEN_GENERAL_TEXT first.
static func load_from_text(cfg_text: String, folder_path: String, is_from_player: bool = false) -> ModManifest:
	var manifest: ModManifest = ModManifest.new()
	manifest.folder = folder_path.trim_suffix("/") + "/"
	var path: String = manifest.folder + FILE_NAME
	manifest.config = ConfigFile.new()
	# before parse ∵ parse itself builds the objects
	if is_from_player or not manifest.folder.begins_with(ModLoader.CORE_MODS_DIR):
		manifest.is_general = true
		for forbidden: String in FORBIDDEN_GENERAL_TEXT:
			if cfg_text.contains(forbidden):
				Log.error("%s: \"%s\" not allowed in mod of player, it can run code" % [path, forbidden])
				return null
	if manifest.config.parse(cfg_text) != OK:
		Log.error("%s: not valid cfg" % path)
		return null
	manifest.mod_namespace = manifest.config.get_value("mod", "namespace", "")
	manifest.id = manifest.config.get_value("mod", "id", "")
	manifest.version = manifest.config.get_value("mod", "version", "")
	manifest.description = manifest.config.get_value("mod", "description", "")
	manifest.engine = manifest.config.get_value("mod", "engine", "")
	manifest.entry = manifest.config.get_value("mod", "entry", "")
	var is_valid: bool = true
	for field: String in ["namespace", "id"]:
		var value: String = manifest.config.get_value("mod", field, "")
		if not _name_regex.search(value):
			Log.error("%s: %s \"%s\" must match %s" % [path, field, value, NAME_PATTERN])
			is_valid = false
	if manifest.is_general and manifest.mod_namespace == CORE_NAMESPACE:
		Log.error("%s: namespace \"%s\" is only for mods inside the game" % [path, CORE_NAMESPACE])
		is_valid = false
	# folder = <namespace>/<id>/ ∴ 2 mods never write same files
	var folder_parts: PackedStringArray = manifest.folder.trim_suffix("/").split("/")
	if folder_parts.size() < 2 or folder_parts[-1] != manifest.id or folder_parts[-2] != manifest.mod_namespace:
		Log.error("%s: folder must be <namespace>/<id>/ = %s/%s/" % [path, manifest.mod_namespace, manifest.id])
		is_valid = false
	if not _version_regex.search(manifest.version):
		Log.error("%s: version \"%s\" must be semver like 1.0.0" % [path, manifest.version])
		is_valid = false
	if manifest.engine != "" and not _engine_regex.search(manifest.engine):
		Log.error("%s: engine \"%s\" must be <major>.<minor> like 4.7" % [path, manifest.engine])
		is_valid = false
	if manifest.entry != "" and (manifest.entry.get_file() != manifest.entry or manifest.entry.get_extension() not in ["sgd", "elf"]):
		Log.error("%s: entry \"%s\" must be a .sgd/.elf file name in mod folder" % [path, manifest.entry])
		is_valid = false
	# SgdModLoader refuses ids that are no identifier
	if manifest.entry != "" and not manifest.id.is_valid_ascii_identifier():
		Log.error("%s: id \"%s\" of sandboxed mod cant start w/ a number" % [path, manifest.id])
		is_valid = false
	if manifest.config.has_section("limits"):
		for key: String in manifest.config.get_section_keys("limits"):
			if key not in SANDBOX_LIMIT_KEYS:
				Log.error("%s: [limits] %s unknown, keys: %s" % [path, key, SANDBOX_LIMIT_KEYS])
				is_valid = false
	if manifest.description.length() > DESCRIPTION_MAX_LENGTH:
		Log.error("%s: description over %d characters" % [path, DESCRIPTION_MAX_LENGTH])
		is_valid = false
	for dependency: String in manifest.config.get_value("load", "dependencies", PackedStringArray()):
		var found: RegExMatch = _dependency_regex.search(dependency)
		if not found:
			Log.error("%s: dependency \"%s\" must be <namespace>/<id>@<version>" % [path, dependency])
			is_valid = false
			continue
		manifest.dependency_ids.append(found.get_string(2))
		manifest.dependency_versions[found.get_string(2)] = found.get_string(3)
	for field: String in ["provides", "requires", "replaces"]:
		var names: Array[String] = manifest.get(field)
		for name: String in manifest.config.get_value("load", field, PackedStringArray()):
			if not _name_regex.search(name):
				Log.error("%s: %s \"%s\" must match %s" % [path, field, name, NAME_PATTERN])
				is_valid = false
			names.append(name)
	return manifest if is_valid else null


## True when version >= minimum, both semver.
static func is_version_at_least(version: String, minimum: String) -> bool:
	var have: RegExMatch = _version_regex.search(version)
	var need: RegExMatch = _version_regex.search(minimum)
	for part: int in [1, 2, 3]:
		if have.get_string(part).to_int() != need.get_string(part).to_int():
			return have.get_string(part).to_int() > need.get_string(part).to_int()
	return true


## [code]<major>.<minor>[/code] of Godot game runs on, what [member engine] of code mods must be.
static func get_running_engine() -> String:
	var info: Dictionary = Engine.get_version_info()
	return "%d.%d" % [info["major"], info["minor"]]


## [code]"<namespace>/<id>"[/code], key of mod in [GeneralMods] enabled file.
func get_key() -> String:
	return "%s/%s" % [mod_namespace, id]


## Path of SCRIPT_FILE/"" when mod has none (data mods never have one).
func get_script_path() -> String:
	if is_data:
		return ""
	# ResourceLoader ∵ export turns .gd into .gdc + .remap, FileAccess would miss it
	return folder + SCRIPT_FILE if ResourceLoader.exists(folder + SCRIPT_FILE) else ""


## [code][patch <kind> <id>][/code] sections, as section names.
func get_patch_sections() -> PackedStringArray:
	return _get_sections_starting_with(PATCH_SECTION_PREFIX)


## [code][asset <res path>][/code] sections, as section names.
func get_asset_sections() -> PackedStringArray:
	return _get_sections_starting_with(ASSET_SECTION_PREFIX)


## [code][new <kind> <name>][/code] sections, as section names.
func get_new_sections() -> PackedStringArray:
	return _get_sections_starting_with(NEW_SECTION_PREFIX)


## [code][spawn <level id> <node name>][/code] sections, as section names.
func get_spawn_sections() -> PackedStringArray:
	return _get_sections_starting_with(SPAWN_SECTION_PREFIX)


## Default of setting key from [code][config][/code], null when mod has no such setting.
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


func _get_sections_starting_with(prefix: String) -> PackedStringArray:
	return PackedStringArray(Array(config.get_sections()).filter(func(section: String) -> bool: return section.begins_with(prefix)))
