# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [DebtCollector].
class_name DebtCollectorProfile
extends Profile

## Highest sanity zone it comes in.
@export var call_zone: int = 1
## Metres from player, toward camera ∴ in view.
@export var distance: float = 1.8
