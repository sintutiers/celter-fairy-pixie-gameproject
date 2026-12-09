# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [Profile]: based_on fills fields left at default from parent, check_values fails loudly,
## [method ModLoader.write_profile_values] lists every value as patch lines.
extends GutTest

const DUMP_PATH: String = "user://test_tuning_dump.cfg"


func after_all() -> void:
	DirAccess.remove_absolute(DUMP_PATH)


func test_variant_takes_parent_values_it_left_at_default() -> void:
	if ModLoader.get_content_path(ModLoader.PROFILE_KIND, "profiled:calm") == "":
		assert_true(ModLoader.load_mod_folders(PackedStringArray(["res://scripts/test/fixtures/mods/test/profiled"])))
	var variant: SanityProfile = load(ModLoader.get_content_path(ModLoader.PROFILE_KIND, "profiled:calm_variant"))
	assert_eq(variant.max_sanity, 80.0, "from parent")
	assert_eq(variant.drain_per_second, 2.0, "own value wins")


func test_variant_follows_parent_change_until_own_value() -> void:
	if ModLoader.get_content_path(ModLoader.PROFILE_KIND, "profiled:calm") == "":
		assert_true(ModLoader.load_mod_folders(PackedStringArray(["res://scripts/test/fixtures/mods/test/profiled"])))
	var variant: SanityProfile = load(ModLoader.get_content_path(ModLoader.PROFILE_KIND, "profiled:calm_variant"))
	assert_true(ModLoader.set_profile_value("profiled:calm", "max_sanity", 90.0))
	assert_eq(variant.max_sanity, 90.0, "parent change reaches variant")
	assert_true(ModLoader.set_profile_value("profiled:calm", "drain_per_second", 0.1))
	assert_eq(variant.drain_per_second, 2.0, "own value stays")
	assert_true(ModLoader.set_profile_value("profiled:calm_variant", "max_sanity", 70.0))
	assert_true(ModLoader.set_profile_value("profiled:calm", "max_sanity", 80.0))
	assert_eq(variant.max_sanity, 70.0, "own tweak ends inheriting")
	assert_true(ModLoader.set_profile_value("profiled:calm", "drain_per_second", 0.5))


func test_item_based_on_other_item() -> void:
	if ModLoader.get_content_path(ModLoader.PROFILE_KIND, "profiled:calm") == "":
		assert_true(ModLoader.load_mod_folders(PackedStringArray(["res://scripts/test/fixtures/mods/test/profiled"])))
	var copy: ItemData = ItemData.load_item_by_id("profiled:bread_copy")
	assert_eq(copy.display_name, "Copied bread")
	assert_eq(copy.sanity_restore, ItemData.load_item_by_id("bread").sanity_restore, "rest from base:bread")


func test_wrong_values_fail_loudly() -> void:
	var profile: SanityProfile = SanityProfile.new()
	profile.max_sanity = 0.0
	assert_false(profile.check_values())
	assert_push_error("max_sanity must be above 0")


func test_dump_lists_every_profile_value() -> void:
	assert_true(ModLoader.write_profile_values(DUMP_PATH, true))
	var dump: String = FileAccess.get_file_as_string(DUMP_PATH)
	assert_string_contains(dump, "[patch profile base:sanity]")
	assert_string_contains(dump, "; drain_per_second = 1.0")


func test_base_campaign_points_at_loaded_levels() -> void:
	var campaign: CampaignProfile = Profile.load_by_id("base:campaign") as CampaignProfile
	assert_true(campaign.check_values())
	assert_eq(campaign.start_level, "base:tutorial")



func test_camera_tuning_sets_phantom_camera_live() -> void:
	var camera: PhantomCamera3D = PhantomCamera3D.new()
	camera.camera_3d_resource = Camera3DResource.new()
	var tuning: PlayerCameraTuning = PlayerCameraTuning.new()
	# own profile ∵ base:camera is shared w/ every other test
	tuning.profile = CameraProfile.new()
	tuning.profile.spring_length = 7.0
	tuning.profile.fov = 60.0
	camera.add_child(tuning)
	add_child_autofree(camera)
	assert_eq(camera.get_spring_length(), 7.0)
	assert_eq(camera.get_fov(), 60.0)
	tuning.profile.spring_length = 3.0
	tuning.profile.emit_changed()
	assert_eq(camera.get_spring_length(), 3.0, "profile change reaches camera")
