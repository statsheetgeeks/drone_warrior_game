@tool
extends EditorPlugin
## Only for building the Android app. The game itself talks to the ads in scripts/ads.gd.

var _export := AdMobExport.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


class AdMobExport extends EditorExportPlugin:
	const BIN := "res://addons/admob_export/bin/poing-godot-admob-%s-%s.aar"
	const SDK := "com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.4.0"   # the version that the libraries were made with

	func _get_name() -> String:
		return "AdMobExport"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var kind := "debug" if debug else "release"
		return [BIN % ["ads", kind], BIN % ["core", kind]]

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return [SDK, "androidx.constraintlayout:constraintlayout:2.2.0"]

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, debug: bool) -> String:
		if not debug and Ads.is_practice(false):
			push_warning("ads.cfg has no AdMob IDs yet, so this app shows Google's test ads, which earn nothing.")
		return '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/>\n' % Ads.app_id()
