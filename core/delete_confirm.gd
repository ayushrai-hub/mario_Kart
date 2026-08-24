class_name DeleteConfirm
extends RefCounted

static func confirm(text: String, on_confirmed: Callable) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.dialog_text = text
	dialog.ok_button_text = "Yes, delete"
	dialog.cancel_button_text = "Cancel"
	dialog.confirmed.connect(on_confirmed)
	SceneRouter._root.add_child(dialog)
	dialog.popup_centered()
