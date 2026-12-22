# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [ShrinkingSanctuary].
class_name ShrinkingSanctuaryProfile
extends Profile

## Until it dies, each done one takes same share of radius.
@export var tasks: int = 3
## Seconds.
@export var shrink_time: float = 2.0
