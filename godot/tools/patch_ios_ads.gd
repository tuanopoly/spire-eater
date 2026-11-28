## Links Google's ad SDK into the exported Xcode project. The AdMob plugin does this after an
## export on Godot 4.7, one frame later, but a command-line export quits before that frame, so
## the Codemagic build runs this after its export and signing steps. Run from the godot folder:
##   godot --headless --path . --script tools/patch_ios_ads.gd
## Godot 4.8 links the package during the export, and this step can go.
extends SceneTree

const PbxprojService := preload("res://addons/admob/internal/services/pbxproj_service.gd")


func _init() -> void:
	var path := ProjectSettings.globalize_path("res://build/ios/SpireEater.xcodeproj/project.pbxproj")
	if not FileAccess.file_exists(path):
		push_error("No exported Xcode project at " + path)
		quit(1)
		return
	PbxprojService.patch(path)
	var patched := FileAccess.get_file_as_string(path).contains("admob_spm")
	print("Linked the ad SDK package" if patched else "The ad SDK package is still not linked")
	quit(0 if patched else 1)
