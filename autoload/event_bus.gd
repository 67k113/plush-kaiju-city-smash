extends Node

signal damage_scored(usd: int)
signal score_changed(total: int, increment: int)
signal collapsed(at: Vector3, direction: Vector3)


signal shop_ruined(at: Vector3)


signal trial_event(event: String)


signal tower_collapsed(at: Vector3)
signal effect(kind: String, at: Vector3)
signal footstep(pose: Transform3D, side: int)
