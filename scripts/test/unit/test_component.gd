# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [Component] base: missing wiring errors on setup instead of crashing later.
extends GutTest


#region Fail loudly
# not wired by body ∴ every dependency is missing
func test_unwired_component_errors() -> void:
	add_child_autofree(InteractionComponent.new())
	# _on_setup is deferred, 1 frame can be flaky (GUT Awaiting docs)
	await wait_process_frames(2)
	assert_push_error("missing required dependencies")
#endregion
