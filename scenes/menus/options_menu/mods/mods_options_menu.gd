# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Mods tab of settings menu: Tree w/ on/off /mod of player ([GeneralMods]) + its [code][config][/code]
## settings as editable cells, mod sets, import/open folder, launch vanilla. Saves on every edit like
## other tabs. Choices take effect on next start ∵ mods load once, before game content is used.
## [ModsWindow] shows it w/ only_new on start when new/updated mods were found.
class_name ModsOptionsMenu
extends MarginContainer

## Numbers settings can take in their cell.
const SETTING_RANGE: Vector2 = Vector2(-1e9, 1e9)
## Width of version/type + setting value column.
const VALUE_COLUMN_WIDTH: int = 240
## Text of code mods, they can do anything a program can.
const CODE_MOD_COLOR: Color = Color(0.9, 0.3, 0.4)

## On = only mods never chosen on/off in their version, ∅ sets/folder/vanilla row.
@export var only_new: bool = false

# held ∵ browser calls it after picker closes, freed callback = ∅ call
var _web_import_callback: JavaScriptObject

@onready var _note: Label = %Note
@onready var _mod_tree: Tree = %ModTree
@onready var _action_row: Control = %ActionRow
@onready var _set_box: Control = %SetBox
@onready var _mod_sets: OptionButton = %ModSets
@onready var _load_set_button: Button = %LoadSetButton
@onready var _set_name: LineEdit = %SetName
@onready var _folder_button: Button = %FolderButton
@onready var _vanilla_box: CheckBox = %VanillaBox


func _ready() -> void:
	# web has ∅ folder player can reach ∴ browser file picker copies zip into it
	_folder_button.text = "Import mod (.zip)" if OS.has_feature("web") else "Open mods folder"
	_mod_tree.set_column_expand(1, false)
	_mod_tree.set_column_custom_minimum_width(1, VALUE_COLUMN_WIDTH)
	_vanilla_box.button_pressed = GeneralMods.is_vanilla
	_note.visible = not only_new
	_action_row.visible = not only_new
	_set_box.visible = not only_new
	list_mods()


## Fills tree w/ every mod/only new ones, see only_new.
func list_mods() -> void:
	_mod_tree.clear()
	var root: TreeItem = _mod_tree.create_item()
	var manifests: Array[ModManifest] = GeneralMods.find_new_mods() if only_new else GeneralMods.find_mods()
	if manifests.is_empty():
		root.create_child().set_text(0, "No mods yet. Put mod zips in %s" % ProjectSettings.globalize_path(GeneralMods.USER_MODS_DIR))
	for manifest: ModManifest in manifests:
		var mod_item: TreeItem = root.create_child()
		mod_item.set_cell_mode(0, TreeItem.CELL_MODE_CHECK)
		mod_item.set_editable(0, true)
		mod_item.set_checked(0, GeneralMods.is_enabled(manifest))
		mod_item.set_text(0, manifest.get_key())
		mod_item.set_tooltip_text(0, manifest.description)
		if manifest.is_data:
			mod_item.set_text(1, "%s  data" % manifest.version)
		elif manifest.is_sandboxed:
			mod_item.set_text(1, "%s  sandboxed" % manifest.version)
			mod_item.set_tooltip_text(1, "Runs code in a sandbox. It can only use what the game hands it.")
		else:
			mod_item.set_text(1, "%s  runs code" % manifest.version)
			mod_item.set_custom_color(1, CODE_MOD_COLOR)
			mod_item.set_tooltip_text(1, "Can do anything a program on your computer can. Only turn on if you trust who made it.")
		mod_item.set_metadata(0, manifest)
		if manifest.config.has_section("config"):
			for key: String in manifest.config.get_section_keys("config"):
				_add_setting_item(mod_item.create_child(), key, GeneralMods.get_config_value(manifest, key))
	_list_mod_sets()


## Saves on/off + settings of mods in tree. is_enabling false = every shown mod off
## (new mods popup closed w/o saving: asked once, stays off).
func save_choices(is_enabling: bool = true) -> void:
	for mod_item: TreeItem in _mod_tree.get_root().get_children():
		var manifest: ModManifest = mod_item.get_metadata(0) as ModManifest
		if not manifest:
			continue
		GeneralMods.set_enabled(manifest, is_enabling and mod_item.is_checked(0))
		if not is_enabling:
			continue
		for item: TreeItem in mod_item.get_children():
			var default: Variant = manifest.get_config_default(item.get_text(0))
			GeneralMods.set_config_value(manifest, item.get_text(0), _read_setting(item, typeof(default)))


func _add_setting_item(item: TreeItem, key: String, value: Variant) -> void:
	item.set_text(0, key)
	item.set_editable(1, true)
	match typeof(value):
		TYPE_BOOL:
			item.set_cell_mode(1, TreeItem.CELL_MODE_CHECK)
			item.set_checked(1, value)
		TYPE_INT, TYPE_FLOAT:
			item.set_cell_mode(1, TreeItem.CELL_MODE_RANGE)
			item.set_range_config(1, SETTING_RANGE.x, SETTING_RANGE.y, 1.0 if typeof(value) == TYPE_INT else 0.01)
			item.set_range(1, value)
		_:
			item.set_text(1, str(value))


func _read_setting(item: TreeItem, type: int) -> Variant:
	match type:
		TYPE_BOOL:
			return item.is_checked(1)
		TYPE_INT:
			return int(item.get_range(1))
		TYPE_FLOAT:
			return item.get_range(1)
	return item.get_text(1)


# only_new saves on window Save/close instead, see [ModsWindow]
func _on_mod_tree_item_edited() -> void:
	if not only_new:
		save_choices()


func _list_mod_sets() -> void:
	_mod_sets.clear()
	for set_name: String in GeneralMods.get_mod_sets():
		_mod_sets.add_item(set_name)
	_load_set_button.disabled = _mod_sets.item_count == 0


func _on_load_set_button_pressed() -> void:
	if GeneralMods.load_mod_set(_mod_sets.get_item_text(_mod_sets.selected)):
		list_mods()


func _on_save_set_button_pressed() -> void:
	if GeneralMods.save_mod_set(_set_name.text):
		_list_mod_sets()


func _on_vanilla_box_toggled(is_on: bool) -> void:
	GeneralMods.is_vanilla = is_on


func _on_folder_button_pressed() -> void:
	if OS.has_feature("web"):
		_import_mod_on_web()
		return
	DirAccess.make_dir_recursive_absolute(GeneralMods.USER_MODS_DIR)
	OS.shell_open(ProjectSettings.globalize_path(GeneralMods.USER_MODS_DIR))


# ∅ built-in web upload (FileDialog cant reach host files on web) ∴ browser file input.
# zip comes back as base64 ∵ typed arrays dont cross JavaScriptBridge
func _import_mod_on_web() -> void:
	_web_import_callback = JavaScriptBridge.create_callback(_on_web_mod_file_read)
	JavaScriptBridge.get_interface("window").set("godotModImport", _web_import_callback)
	JavaScriptBridge.eval("""
		(function () {
			const input = document.createElement("input");
			input.type = "file";
			input.accept = ".zip";
			input.onchange = function () {
				const file = input.files[0];
				if (!file) return;
				const reader = new FileReader();
				reader.onload = function () {
					const bytes = new Uint8Array(reader.result);
					let binary = "";
					for (let i = 0; i < bytes.length; i += 32768) {
						binary += String.fromCharCode.apply(null, bytes.subarray(i, i + 32768));
					}
					window.godotModImport(file.name, btoa(binary));
				};
				reader.readAsArrayBuffer(file);
			};
			input.click();
		})();
	""")


func _on_web_mod_file_read(args: Array) -> void:
	var file_name: String = str(args[0]).get_file()
	DirAccess.make_dir_recursive_absolute(GeneralMods.USER_MODS_DIR)
	var file: FileAccess = FileAccess.open(GeneralMods.USER_MODS_DIR + file_name, FileAccess.WRITE)
	if not file:
		Log.error("could not store %s" % file_name)
		return
	file.store_buffer(Marshalls.base64_to_raw(str(args[1])))
	file.close()
	list_mods()
