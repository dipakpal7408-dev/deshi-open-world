class_name CreditsPanel
extends PanelContainer
## Credits & legal notice panel for DESI OPEN WORLD: UTTAR PRADESH.

signal closed

@onready var _close_btn: Button = %CreditsCloseButton


func _ready() -> void:
	if _close_btn != null:
		_close_btn.pressed.connect(func() -> void:
			visible = false
			closed.emit()
		)
