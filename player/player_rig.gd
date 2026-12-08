extends Node3D
## The player: headset and hands when OpenXR is running, otherwise a desktop
## fly camera for testing. Drop one into any scene where the player starts.

## Desktop camera height above the rig (eye height).
@export var desktop_eye_height: float = 1.6
## Desktop camera pitch; negative looks down.
@export_range(-85.0, 85.0) var desktop_pitch_degrees: float = -11.5

const _SAVED_XR_YAW_META := &"player_rig_saved_xr_yaw"

var xr_interface: XRInterface
var _using_xr: bool = false


func _ready():
	xr_interface = XRServer.find_interface("OpenXR")
	var force_desktop := "--desktop" in OS.get_cmdline_user_args()
	if not force_desktop and xr_interface and xr_interface.is_initialized():
		_using_xr = true
		print("OpenXR initialized successfully")

		# Turn off v-sync!
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

		# Change our main viewport to output to the HMD
		get_viewport().use_xr = true
		$XROrigin3D/XRCamera3D.make_current()
		_restore_xr_yaw()
	else:
		get_viewport().use_xr = false
		# Untracked hands would just sit on the floor, so switch them off.
		$XROrigin3D.hide()
		$XROrigin3D.process_mode = Node.PROCESS_MODE_DISABLED
		$DesktopPlayer.position.y = desktop_eye_height
		$DesktopPlayer/Camera3D.rotation.x = deg_to_rad(desktop_pitch_degrees)
		$DesktopPlayer.activate()
		print("Desktop mode: WASD move, Q/E down/up, Shift boost, mouse look, left click press, Escape releases cursor")


func _exit_tree() -> void:
	if _using_xr and get_tree():
		get_tree().set_meta(_SAVED_XR_YAW_META, $XROrigin3D.rotation.y)


func _restore_xr_yaw() -> void:
	var tree := get_tree()
	if not tree or not tree.has_meta(_SAVED_XR_YAW_META):
		return
	var saved_yaw: float = tree.get_meta(_SAVED_XR_YAW_META)
	if is_zero_approx(saved_yaw):
		return
	var origin: XROrigin3D = $XROrigin3D
	var cam_pos: Vector3 = $XROrigin3D/XRCamera3D.transform.origin
	var pivot := Vector3(cam_pos.x, 0.0, cam_pos.z)
	var t1 := Transform3D(Basis(), -pivot)
	var t2 := Transform3D(Basis(), pivot)
	var rot := Transform3D(Basis(Vector3.UP, saved_yaw), Vector3.ZERO)
	origin.transform = (origin.transform * t2 * rot * t1).orthonormalized()
	$XROrigin3D/PlayerBody.global_transform = origin.global_transform
