# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Mods of player in USER_MODS_DIR: .zip w/ every file under [code]mods/<namespace>/<id>/[/code],
## + in debug builds loose folders [code]<namespace>/<id>/[/code] (dev mode, ∅ zipping while making mod).
## Data mod = only DATA_EXTENSIONS ∴ ∅ code runs, mounted like code mods (only raw files in own folder).
## Sandboxed mod = DATA_EXTENSIONS + SANDBOX_EXTENSIONS w/ entry: code runs in sandbox ([SandboxMods]).
## Code mod = anything else: mounted as pack (zip) + loaded like core mod. Runs code on players computer.
## New/updated mods start off. ENABLED_FILE holds choice /mod + version + [code][config][/code] values,
## outside mod managers may write it too. Read by [ModLoader] (same batch as core mods), set in Settings > Mods ([ModsOptionsMenu]).
## Mod set = named copy of ENABLED_FILE in MOD_SETS_DIR ∴ player switches between mod lists + settings.
class_name GeneralMods
extends RefCounted

const USER_MODS_DIR: String = "user://mods/"
const ENABLED_FILE: String = "user://mods/mods.cfg"
const MOD_SETS_DIR: String = "user://mods/sets/"
## Raw files a data mod may hold. Anything else (.gd, .tscn, .tres, .dialogue ...) = code mod.
const DATA_EXTENSIONS: PackedStringArray = ["cfg", "png", "jpg", "jpeg", "webp", "svg", "ogg", "mp3", "wav", "ttf", "otf", "md", "txt"]
## Code files sandboxed mod may hold on top of DATA_EXTENSIONS: SafeGDScript source + compiled program.
const SANDBOX_EXTENSIONS: PackedStringArray = ["sgd", "elf"]
## Folders Godot export puts imported/converted files of mod in, outside mod folder. Names hold
## hash of source path ∴ ∅ clash w/ game, + replace_files off ∴ never overwrite game files.
const GODOT_EXPORT_FOLDERS: PackedStringArray = [".godot/imported/", ".godot/exported/"]
## Files every Godot export zip has. Game has own at same path ∴ ignored after mounting.
const GLOBAL_CLASS_CACHE: String = ".godot/global_script_class_cache.cfg"
const GODOT_EXPORT_FILES: PackedStringArray = ["project.binary", ".godot/uid_cache.bin", GLOBAL_CLASS_CACHE]
## Thunderstore files at zip root (modexport writes them), ignored by game.
const THUNDERSTORE_FILES: PackedStringArray = ["manifest.json", "README.md", "icon.png", "CHANGELOG.md"]

## On = general mods are not loaded this session ("launch vanilla"). Set before first content lookup.
static var is_vanilla: bool = false


## Every mod in USER_MODS_DIR, broken ones left out (error says why).
static func find_mods() -> Array[ModManifest]:
	var found: Array[ModManifest] = []
	if not DirAccess.dir_exists_absolute(USER_MODS_DIR):
		return found
	for file: String in DirAccess.get_files_at(USER_MODS_DIR):
		if file.get_extension() == "zip":
			var manifest: ModManifest = read_zip_mod(USER_MODS_DIR + file)
			if manifest:
				found.append(manifest)
	if OS.is_debug_build():
		for mod_namespace: String in DirAccess.get_directories_at(USER_MODS_DIR):
			for id: String in DirAccess.get_directories_at(USER_MODS_DIR + mod_namespace):
				var manifest: ModManifest = _read_folder("%s%s/%s/" % [USER_MODS_DIR, mod_namespace, id])
				if manifest:
					found.append(manifest)
	return found


## Mods never chosen on/off in this version, [ModsWindow] asks about them on start.
static func find_new_mods() -> Array[ModManifest]:
	var enabled_file: ConfigFile = _read_enabled_file()
	var new_mods: Array[ModManifest] = []
	new_mods.assign(find_mods().filter(
		func(manifest: ModManifest) -> bool: return enabled_file.get_value(manifest.get_key(), "version", "") != manifest.version,
	))
	return new_mods


static func is_enabled(manifest: ModManifest) -> bool:
	var enabled_file: ConfigFile = _read_enabled_file()
	return enabled_file.get_value(manifest.get_key(), "version", "") == manifest.version and enabled_file.get_value(manifest.get_key(), "enabled", false)


## Saves on/off for this version of mod. Takes effect on next start.
static func set_enabled(manifest: ModManifest, enabled: bool) -> void:
	var enabled_file: ConfigFile = _read_enabled_file()
	enabled_file.set_value(manifest.get_key(), "version", manifest.version)
	enabled_file.set_value(manifest.get_key(), "enabled", enabled)
	_write_enabled_file(enabled_file)


## Setting key of mod w/ id: players value/default from its [code][config][/code].
static func get_config_value(manifest: ModManifest, key: String) -> Variant:
	var default: Variant = manifest.get_config_default(key)
	if default == null:
		Log.error("%s: no setting %s in [config]" % [manifest.id, key])
	return _read_enabled_file().get_value(manifest.get_key() + ".config", key, default)


static func set_config_value(manifest: ModManifest, key: String, value: Variant) -> void:
	var enabled_file: ConfigFile = _read_enabled_file()
	enabled_file.set_value(manifest.get_key() + ".config", key, value)
	_write_enabled_file(enabled_file)


## Names of saved mod sets.
static func get_mod_sets() -> PackedStringArray:
	var names: PackedStringArray = []
	if not DirAccess.dir_exists_absolute(MOD_SETS_DIR):
		return names
	for file: String in DirAccess.get_files_at(MOD_SETS_DIR):
		if file.get_extension() == "cfg":
			names.append(file.get_basename())
	return names


## Saves current on/off choices + settings as set w/ name, overwrites set w/ same name.
static func save_mod_set(set_name: String) -> bool:
	if not set_name.is_valid_filename():
		Log.error("mod set name \"%s\" cant be a file name" % set_name)
		return false
	DirAccess.make_dir_recursive_absolute(MOD_SETS_DIR)
	if _read_enabled_file().save(_get_mod_set_path(set_name)) != OK:
		Log.error("could not write mod set %s" % set_name)
		return false
	return true


## Makes set w/ name current choices + settings. Takes effect on next start.
static func load_mod_set(set_name: String) -> bool:
	var mod_set: ConfigFile = ConfigFile.new()
	if mod_set.load(_get_mod_set_path(set_name)) != OK:
		Log.error("no mod set %s in %s" % [set_name, MOD_SETS_DIR])
		return false
	_write_enabled_file(mod_set)
	return true


## Mods [ModLoader] loads w/ core mods: enabled ones, zips mounted first.
static func get_enabled_mods() -> Array[ModManifest]:
	var enabled: Array[ModManifest] = []
	if is_vanilla or Engine.is_editor_hint():
		return enabled
	for manifest: ModManifest in find_mods():
		if not is_enabled(manifest):
			continue
		# web build = playtest build, code of strangers stays off there
		if OS.has_feature("web") and not manifest.is_data:
			Log.warn("%s runs code, code mods are off on web" % manifest.id)
			continue
		# sandboxed code is built against SDK traits, not engine
		if not manifest.is_data and not manifest.is_sandboxed and manifest.engine != ModManifest.get_running_engine():
			Log.error("%s: made for Godot \"%s\", game runs %s, set engine in mod.cfg + export w/ that version" % [manifest.id, manifest.engine, ModManifest.get_running_engine()])
			continue
		# replace_files off ∴ pack can only add, never overwrite game/other mod files
		if manifest.zip_path != "" and not ProjectSettings.load_resource_pack(manifest.zip_path, false):
			Log.error("%s: could not mount %s" % [manifest.id, manifest.zip_path])
			continue
		enabled.append(manifest)
	return enabled


## Path in zip every file of mod must start w/: mods/<namespace>/<id>/ ∴ mounted it lands in own res:// folder.
static func get_zip_prefix(manifest: ModManifest) -> String:
	return "mods/%s/%s/" % [manifest.mod_namespace, manifest.id]


## Reads mod zip w/o loading it: mod.cfg checked, every file under get_zip_prefix (or Godot export
## files, see GODOT_EXPORT_FOLDERS), data/code decided. Zip from Godot "Export PCK/ZIP" w/ only mod
## folder selected works ∴ code mods can hold imported textures, sounds + models. Null + error when broken.
static func read_zip_mod(zip_path: String) -> ModManifest:
	var zip: ZIPReader = ZIPReader.new()
	if zip.open(zip_path) != OK:
		Log.error("%s: not a readable zip" % zip_path)
		return null
	var files: PackedStringArray = PackedStringArray(Array(zip.get_files()).filter(func(file: String) -> bool: return not file.ends_with("/")))
	var cfg_path: String = ""
	for file: String in files:
		if file.get_file() == ModManifest.FILE_NAME and file.count("/") == 3:
			cfg_path = file
	if cfg_path == "":
		Log.error("%s: needs mods/<namespace>/<id>/mod.cfg" % zip_path)
		zip.close()
		return null
	var manifest: ModManifest = ModManifest.load_from_text(zip.read_file(cfg_path).get_string_from_utf8(), "res://" + cfg_path.get_base_dir(), true)
	# text only, never parsed ∵ ConfigFile parse can build objects
	var class_cache_text: String = zip.read_file(GLOBAL_CLASS_CACHE).get_string_from_utf8() if GLOBAL_CLASS_CACHE in files else ""
	zip.close()
	if not manifest:
		return null
	manifest.zip_path = zip_path
	var prefix: String = get_zip_prefix(manifest)
	var outside: PackedStringArray = PackedStringArray(Array(files).filter(
		func(file: String) -> bool: return not file.begins_with(prefix) and not _is_godot_export_file(file) and file not in THUNDERSTORE_FILES,
	))
	if not outside.is_empty():
		Log.error("%s: every file must be in %s, not %s" % [zip_path, prefix, outside])
		return null
	manifest.is_data = Array(files).all(func(file: String) -> bool: return file in THUNDERSTORE_FILES or file.get_extension() in DATA_EXTENSIONS)
	manifest.is_sandboxed = _is_sandboxed(manifest, files)
	if class_cache_text.contains("res://" + prefix):
		Log.warn("%s: class_name in mod scripts is ignored (game keeps own class list), use preload/extends \"res://...\"" % zip_path)
	for file: String in files:
		if file.begins_with(prefix):
			manifest.zip_files.append(file.trim_prefix(prefix))
	return manifest


static func _is_sandboxed(manifest: ModManifest, files: PackedStringArray) -> bool:
	return manifest.entry != "" and Array(files).all(
		func(file: String) -> bool: return file in THUNDERSTORE_FILES or file.get_extension() in DATA_EXTENSIONS + SANDBOX_EXTENSIONS
	)


static func _is_godot_export_file(file: String) -> bool:
	return file in GODOT_EXPORT_FILES or Array(GODOT_EXPORT_FOLDERS).any(func(folder: String) -> bool: return file.begins_with(folder))


static func _read_folder(folder: String) -> ModManifest:
	var manifest: ModManifest = ModManifest.load_from_folder(folder, true)
	if not manifest:
		return null
	manifest.is_data = Array(list_files(folder)).all(func(file: String) -> bool: return file.get_extension() in DATA_EXTENSIONS)
	manifest.is_sandboxed = _is_sandboxed(manifest, list_files(folder))
	return manifest


## Every file below folder (ends w/ "/"), w/ folder in front.
static func list_files(folder: String) -> PackedStringArray:
	var files: PackedStringArray = []
	for subfolder: String in DirAccess.get_directories_at(folder):
		files.append_array(list_files(folder + subfolder + "/"))
	for file: String in DirAccess.get_files_at(folder):
		files.append(folder + file)
	return files


static func _get_mod_set_path(set_name: String) -> String:
	return MOD_SETS_DIR + set_name + ".cfg"


static func _read_enabled_file() -> ConfigFile:
	var enabled_file: ConfigFile = ConfigFile.new()
	# ∅ file = ∅ chosen yet, not error
	if FileAccess.file_exists(ENABLED_FILE):
		enabled_file.load(ENABLED_FILE)
	return enabled_file


static func _write_enabled_file(enabled_file: ConfigFile) -> void:
	DirAccess.make_dir_recursive_absolute(USER_MODS_DIR)
	if enabled_file.save(ENABLED_FILE) != OK:
		Log.error("could not write %s" % ENABLED_FILE)
