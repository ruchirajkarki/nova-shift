@tool
extends EditorPlugin
## Puts Google's ads kit into the Android app. NovaAds.java beside this is our side of it, and
## src/ads.gd in the game talks to that.

const KIT := "com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.7.0"
const CONSENT := "com.google.android.ump:user-messaging-platform:4.0.0"

var _export := Kit.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


class Kit extends EditorExportPlugin:
	func _get_name() -> String:
		return "NovaAds"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return [KIT, CONSENT]

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return """
        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/>
        <meta-data android:name="org.godotengine.plugin.v2.NovaAds" android:value="novashift.NovaAds"/>
""" % _setting("ads/app")

	## Where every player counts as a child, the app doesn't even ask for the advertising id.
	func _get_android_manifest_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		if not _setting("ads/for_children"):
			return ""
		return """
    <uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove"/>
"""

	## As the game will read it, so with the real ads only in an export with the feature "store".
	func _setting(name_: String) -> Variant:
		var features := PackedStringArray(["android", "mobile"])
		features.append_array(get_export_preset().get_custom_features().replace(" ", "").split(",", false))
		return ProjectSettings.get_setting_with_override_and_custom_features(name_, features)
