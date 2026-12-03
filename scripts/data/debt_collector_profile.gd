# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [DebtCollector]. Base game default = base:debt_collector.
class_name DebtCollectorProfile
extends Profile

## Highest sanity zone it comes in.
@export var call_zone: int = 1
## Appears this far from player, toward camera ∴ in view, in metres.
@export var distance: float = 1.8
