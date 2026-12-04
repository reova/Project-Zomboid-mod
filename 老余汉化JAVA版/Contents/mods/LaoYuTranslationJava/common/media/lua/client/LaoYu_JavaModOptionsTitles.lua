-- ModOptions display mappings.
require "PZAPI/ModOptions"

local TITLE_BY_ID = {
    ["Construction1PViewpoint"] = "UI_LaoYu_ModOptionsTitle_Construction1PViewpoint",
    ["FishingView"] = "UI_LaoYu_ModOptionsTitle_FishingView",
    ["ImmersiveDrivingCamera"] = "UI_LaoYu_ModOptionsTitle_ImmersiveDrivingCamera",
    ["ProjectViewpointADS"] = "UI_LaoYu_ModOptionsTitle_ProjectViewpointADS",
    ["ProjectViewpointParkour"] = "UI_LaoYu_ModOptionsTitle_ProjectViewpointParkour",
    ["ProjectViewpointQOL"] = "UI_LaoYu_ModOptionsTitle_ProjectViewpointQOL",
    ["VPInterface"] = "UI_LaoYu_ModOptionsTitle_VPInterface",
    ["Viewpoint"] = "UI_LaoYu_ModOptionsTitle_Viewpoint",
    ["ViewpointAdvancedThrowables"] = "UI_LaoYu_ModOptionsTitle_ViewpointAdvancedThrowables",
    ["ViewpointRollingHills"] = "UI_LaoYu_ModOptionsTitle_ViewpointRollingHills",
    ["ViewpointSourceMovement"] = "UI_LaoYu_ModOptionsTitle_ViewpointSourceMovement",
    ["ViewpointTileFix"] = "UI_LaoYu_ModOptionsTitle_ViewpointTileFix",
    ["ViewpointTrueLighting"] = "UI_LaoYu_ModOptionsTitle_ViewpointTrueLighting",
    ["ViewpointTrueWeathers"] = "UI_LaoYu_ModOptionsTitle_ViewpointTrueWeathers",
    ["isometricnomore"] = "UI_LaoYu_ModOptionsTitle_isometricnomore",
}

local TITLE_BY_NAME = {
    ["Construction 1P Viewpoint"] = "UI_LaoYu_ModOptionsTitle_Construction1PViewpoint",
    ["Immersive Driving"] = "UI_LaoYu_ModOptionsTitle_ImmersiveDrivingCamera",
    ["Project Viewpoint - Isometric No More"] = "UI_LaoYu_ModOptionsTitle_isometricnomore",
    ["Project Viewpoint ADS"] = "UI_LaoYu_ModOptionsTitle_ProjectViewpointADS",
    ["Project Viewpoint Parkour"] = "UI_LaoYu_ModOptionsTitle_ProjectViewpointParkour",
    ["Project Viewpoint QOL"] = "UI_LaoYu_ModOptionsTitle_ProjectViewpointQOL",
    ["Source Movement"] = "UI_LaoYu_ModOptionsTitle_ViewpointSourceMovement",
    ["True Weathers & Lighting: lighting"] = "UI_LaoYu_ModOptionsTitle_ViewpointTrueLighting",
    ["True Weathers & Lighting: weather"] = "UI_LaoYu_ModOptionsTitle_ViewpointTrueWeathers",
    ["Viewpoint"] = "UI_LaoYu_ModOptionsTitle_Viewpoint",
    ["Viewpoint - Advanced Throwables"] = "UI_LaoYu_ModOptionsTitle_ViewpointAdvancedThrowables",
    ["Viewpoint Fishing"] = "UI_LaoYu_ModOptionsTitle_FishingView",
    ["Viewpoint Interface"] = "UI_LaoYu_ModOptionsTitle_VPInterface",
    ["Viewpoint Rolling Hills"] = "UI_LaoYu_ModOptionsTitle_ViewpointRollingHills",
    ["Viewpoint Tile Fix"] = "UI_LaoYu_ModOptionsTitle_ViewpointTileFix",
}

local OPTION_FIELD_KEYS = {
    ["FishingView"] = {
        ["biteSpeed"] = {
            ["name"] = { source = "Viewpoint Fishing fast-forward when a fish bites", key = "UI_LaoYu_ModOptionsText_FishingView_biteSpeed_Name" },
            ["tooltip"] = { source = "Single player only. If time is fast-forwarded while your line is out, this is what happens the moment a fish bites: pause the game, drop back to normal speed, or keep going.", key = "UI_LaoYu_ModOptionsText_FishingView_biteSpeed_Tooltip" },
        },
        ["splashes3d"] = {
            ["name"] = { source = "Viewpoint Fishing animated fishing spots", key = "UI_LaoYu_ModOptionsText_FishingView_splashes3d_Name" },
            ["tooltip"] = { source = "Untick to hide the fishing spot rings and spray in 3D. Fishing itself keeps working.", key = "UI_LaoYu_ModOptionsText_FishingView_splashes3d_Tooltip" },
        },
        ["water3dOn"] = {
            ["name"] = { source = "Viewpoint Fishing animated water", key = "UI_LaoYu_ModOptionsText_FishingView_water3dOn_Name" },
            ["tooltip"] = { source = "Set by the mod each time you switch shader packs: on for Viewpoint's own looks and True Weathers, off for Minecraft packs that draw their own water. Change it if your pack's water is missing or looks wrong (tick it), or if you'd rather see your pack's own water (untick it).", key = "UI_LaoYu_ModOptionsText_FishingView_water3dOn_Tooltip" },
        },
    },
    ["ImmersiveDrivingCamera"] = {
        ["accelerationEnabled"] = {
            ["name"] = { source = "Enable acceleration movement", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_accelerationEnabled_Name" },
            ["tooltip"] = { source = "Move the head backward when accelerating.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_accelerationEnabled_Tooltip" },
        },
        ["accelerationStrength"] = {
            ["name"] = { source = "Acceleration strength (percent)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_accelerationStrength_Name" },
            ["tooltip"] = { source = "100 percent keeps the current effect. 0 percent removes acceleration movement.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_accelerationStrength_Tooltip" },
        },
        ["bodyMovementEnabled"] = {
            ["name"] = { source = "Enable body movement", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_bodyMovementEnabled_Name" },
            ["tooltip"] = { source = "Move the torso, shoulders and head of drivers and passengers during acceleration, braking, collisions and turns. Independent of camera effects.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_bodyMovementEnabled_Tooltip" },
        },
        ["bodyMovementStrength"] = {
            ["name"] = { source = "Body movement strength (percent)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_bodyMovementStrength_Name" },
            ["tooltip"] = { source = "100 percent uses visible, smoothly damped seated body motion. 0 percent removes it. Driver arms compensate to preserve the steering grip; pelvis and legs stay seated.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_bodyMovementStrength_Tooltip" },
        },
        ["bodyPreview"] = {
            ["name"] = { source = "Preview body movement (5 seconds)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_bodyPreview_Name" },
            ["tooltip"] = { source = "Apply settings, then close Options. In a vehicle, the local torso leans briefly even on the spot. This tests the body renderer without driving.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_bodyPreview_Tooltip" },
        },
        ["brakingEnabled"] = {
            ["name"] = { source = "Enable braking movement", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_brakingEnabled_Name" },
            ["tooltip"] = { source = "Move the head forward when slowing down.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_brakingEnabled_Tooltip" },
        },
        ["brakingStrength"] = {
            ["name"] = { source = "Braking strength (percent)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_brakingStrength_Name" },
            ["tooltip"] = { source = "Scales the movement caused by slowing down. Impact impulses have their own setting.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_brakingStrength_Tooltip" },
        },
        ["corneringEnabled"] = {
            ["name"] = { source = "Enable cornering sway", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_corneringEnabled_Name" },
            ["tooltip"] = { source = "Move the head outward in a turn, based on speed and actual vehicle rotation.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_corneringEnabled_Tooltip" },
        },
        ["corneringStrength"] = {
            ["name"] = { source = "Cornering sway strength (percent)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_corneringStrength_Name" },
            ["tooltip"] = { source = "100 percent keeps the current sideways movement.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_corneringStrength_Tooltip" },
        },
        ["enabled"] = {
            ["name"] = { source = "Enable driving camera effects", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_enabled_Name" },
            ["tooltip"] = { source = "Turn all camera effects on or off.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_enabled_Tooltip" },
        },
        ["follow"] = {
            ["name"] = { source = "Follow vehicle rotation (fixed camera)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_follow_Name" },
            ["tooltip"] = { source = "On: looking direction follows the vehicle while you can still look around. Off: turns do not rotate your looking direction. Motion effects remain relative to the vehicle.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_follow_Tooltip" },
        },
        ["headLookEnabled"] = {
            ["name"] = { source = "Enable head look", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_headLookEnabled_Name" },
            ["tooltip"] = { source = "Turn the seated head with Viewpoint mouse look. Drivers and passengers; singleplayer and multiplayer. Limited to 90 degrees sideways and 25 degrees vertically. Independent of camera effects.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_headLookEnabled_Tooltip" },
        },
        ["ignitionEnabled"] = {
            ["name"] = { source = "Enable ignition hand animation", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_ignitionEnabled_Name" },
            ["tooltip"] = { source = "Reach below and inward for the ignition with the right hand. Includes quick key insertion/removal gestures and the engine-start gesture. Independent of steering hand movement. Hotwired vehicles are skipped.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_ignitionEnabled_Tooltip" },
        },
        ["impactStrength"] = {
            ["name"] = { source = "Impact strength (percent)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_impactStrength_Name" },
            ["tooltip"] = { source = "Scales collision impulses, including the stronger response to solid objects. Maximum movement remains limited.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_impactStrength_Tooltip" },
        },
        ["impactsEnabled"] = {
            ["name"] = { source = "Enable impact response", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_impactsEnabled_Name" },
            ["tooltip"] = { source = "Enable impact impulses from collisions and sudden speed loss.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_impactsEnabled_Tooltip" },
        },
        ["passengerLapEnabled"] = {
            ["name"] = { source = "Rest passenger hands on lap", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_passengerLapEnabled_Name" },
            ["tooltip"] = { source = "Lower empty hands above the thighs during settled seated idle. Skips held items, actions, seat changes and unsupported rigs. Driver steering and ignition are unaffected.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_passengerLapEnabled_Tooltip" },
        },
        ["pitchEnabled"] = {
            ["name"] = { source = "Enable head pitch", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_pitchEnabled_Name" },
            ["tooltip"] = { source = "Enable head nodding from acceleration, braking and impacts.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_pitchEnabled_Tooltip" },
        },
        ["pitchStrength"] = {
            ["name"] = { source = "Head pitch strength (percent)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_pitchStrength_Name" },
            ["tooltip"] = { source = "Scales head nodding. The maximum head angle stays limited to 15 degrees.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_pitchStrength_Tooltip" },
        },
        ["reset"] = {
            ["name"] = { source = "Reset to defaults", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_reset_Name" },
            ["tooltip"] = { source = "Restore the current preset: all effects enabled, strengths and response speed at 100 percent. Click Apply to save.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_reset_Tooltip" },
        },
        ["returnSpeed"] = {
            ["name"] = { source = "Head response speed (percent)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_returnSpeed_Name" },
            ["tooltip"] = { source = "100 percent keeps the current spring response. Lower values feel heavier; higher values react and return faster.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_returnSpeed_Tooltip" },
        },
        ["roadVibrationStartSpeed"] = {
            ["name"] = { source = "Start speed (km/h)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_roadVibrationStartSpeed_Name" },
            ["tooltip"] = { source = "Camera and driver vibration grow steadily from this speed and reach full strength at 100 km/h.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_roadVibrationStartSpeed_Tooltip" },
        },
        ["speedShakeEnabled"] = {
            ["name"] = { source = "Enable road vibration", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_speedShakeEnabled_Name" },
            ["tooltip"] = { source = "Adds first-person camera vibration and light driver torso motion above the configured speed. Body motion uses the existing Body movement setting. Pauses when aiming.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_speedShakeEnabled_Tooltip" },
        },
        ["speedShakeStrength"] = {
            ["name"] = { source = "Vibration strength (percent)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_speedShakeStrength_Name" },
            ["tooltip"] = { source = "Scales the camera and driver effects. The speed effect reaches full strength at 100 km/h. Set to 0 percent to turn it off.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_speedShakeStrength_Tooltip" },
        },
        ["steeringHandsEnabled"] = {
            ["name"] = { source = "Enable steering hand movement", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_steeringHandsEnabled_Name" },
            ["tooltip"] = { source = "Animate the driver's arms using vehicle steering, including remote drivers. Passengers keep their normal pose. Independent of camera effects.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_steeringHandsEnabled_Tooltip" },
        },
        ["steeringHandsStrength"] = {
            ["name"] = { source = "Steering hand movement (percent)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_steeringHandsStrength_Name" },
            ["tooltip"] = { source = "100 percent allows up to 55 degrees of hand movement. Smoothed and limited to 75 degrees; arms do not stretch. Vehicle wheel meshes are not changed.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_steeringHandsStrength_Tooltip" },
        },
        ["subtleBodyEnabled"] = {
            ["name"] = { source = "Enable subtle body movement", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_subtleBodyEnabled_Name" },
            ["tooltip"] = { source = "Slow, small seated torso motion for drivers and passengers, independent of mouse look. Driver hands keep their wheel grips; hips and legs stay seated.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_subtleBodyEnabled_Tooltip" },
        },
        ["subtleBodyStrength"] = {
            ["name"] = { source = "Subtle body movement (percent)", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_subtleBodyStrength_Name" },
            ["tooltip"] = { source = "100 percent uses up to about 1.0 degree forward/back and 0.7 degrees sideways. 0 percent removes this motion. Independent of acceleration and braking effects.", key = "UI_LaoYu_ModOptionsText_ImmersiveDrivingCamera_subtleBodyStrength_Tooltip" },
        },
    },
    ["ProjectViewpointADS"] = {
        ["adsControl"] = {
            ["name"] = { source = "ADS control", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_adsControl_Name" },
            ["tooltip"] = { source = "How sights are raised with a firearm. DayZ style: click the aim button (right mouse) to bring the sights up and keep them there, click again to lower them; hold it for ordinary hip aiming. Leave the game's own 'Toggle aim' option off with it.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_adsControl_Tooltip" },
        },
        ["adsSens"] = {
            ["name"] = { source = "ADS mouse sensitivity", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_adsSens_Name" },
        },
        ["adsSharp"] = {
            ["name"] = { source = "No depth-of-field blur while aiming down sights", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_adsSharp_Name" },
            ["tooltip"] = { source = "Viewpoint shader packs with depth of field focus on the screen centre, which is your sights when ADS, so the world blurs. This keeps the view sharp while sights are up.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_adsSharp_Tooltip" },
        },
        ["aimPriority"] = {
            ["name"] = { source = "Aiming takes priority over menus", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_aimPriority_Name" },
            ["tooltip"] = { source = "While you hold a firearm, the ADS key does not open the vehicle / animal radial menu that shares it (V), and Viewpoint Interface's interaction prompt and action menu step aside while you aim. Lower the gun or holster it to use them.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_aimPriority_Tooltip" },
        },
        ["bipodAuto"] = {
            ["name"] = { source = "Deploy bipods automatically", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_bipodAuto_Name" },
            ["tooltip"] = { source = "Bipods go down by the gun pack's own action when you go prone or rest the gun, and fold when you walk off.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_bipodAuto_Tooltip" },
        },
        ["brightness"] = {
            ["name"] = { source = "Reticle brightness", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_brightness_Name" },
        },
        ["cameraRecoil"] = {
            ["name"] = { source = "Camera recoil", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_cameraRecoil_Name" },
            ["tooltip"] = { source = "Each shot climbs the view and pushes it a little sideways. Part of it settles back, the rest stays: hold the gun down on full auto. Every weapon kicks its own way (pistols snap, rifles push, snipers and shotguns punch).", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_cameraRecoil_Tooltip" },
        },
        ["closeClip"] = {
            ["name"] = { source = "Stop the gun clipping open near the camera while aiming", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_closeClip_Name" },
            ["tooltip"] = { source = "Moves the camera's near clip plane from 5 cm to about 1 cm while sights are up, so the receiver and stock right under your eye are drawn instead of being cut open.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_closeClip_Tooltip" },
        },
        ["color"] = {
            ["name"] = { source = "Illuminated reticle colour", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_color_Name" },
        },
        ["developer"] = {
            ["name"] = { source = "Developer / calibration mode", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_developer_Name" },
            ["tooltip"] = { source = "Enables the calibration window, extra logging and the validator.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_developer_Tooltip" },
        },
        ["eyeBox"] = {
            ["name"] = { source = "Scope eye box (lens shadow when misaligned)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_eyeBox_Name" },
        },
        ["hideCrosshair"] = {
            ["name"] = { source = "Hide Viewpoint's crosshair while aiming down sights", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_hideCrosshair_Name" },
        },
        ["hipSpread"] = {
            ["name"] = { source = "Hip-fire spread", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_hipSpread_Name" },
            ["tooltip"] = { source = "Shots from the hip go somewhere inside a cone that depends on the weapon (wide for snipers and machine guns, tight for pistols), grows while moving or running and shrinks with Aiming skill. Aim down the sights to hit at range. Works with Viewpoint True Ballistics. Not added while Viewpoint's own 'Gunplay Rework (0.1.6)' setting is on: its aim ring already spreads hip fire.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_hipSpread_Tooltip" },
        },
        ["inertia"] = {
            ["name"] = { source = "Weapon inertia when turning", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_inertia_Name" },
        },
        ["ironDist"] = {
            ["name"] = { source = "Iron sight / red dot distance (long guns)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_ironDist_Name" },
            ["tooltip"] = { source = "How far in front of your eye the gun sits when aiming down sights. Higher = smaller front sight, more of the target visible and less of your hands near the camera, but past about 1.3 the arms stretch to reach. Pistols are not affected. Does not change where you hit.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_ironDist_Tooltip" },
        },
        ["lensSize"] = {
            ["name"] = { source = "Scope lens size on screen", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_lensSize_Name" },
        },
        ["lowReady"] = {
            ["name"] = { source = "Low ready when not aiming (first person)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_lowReady_Name" },
            ["tooltip"] = { source = "Lowers the muzzle a little while you hold a firearm without aiming. Off by default.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_lowReady_Tooltip" },
        },
        ["lowReadyAmount"] = {
            ["name"] = { source = "Low ready amount", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_lowReadyAmount_Name" },
        },
        ["pipQuality"] = {
            ["name"] = { source = "Picture-in-picture quality", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_pipQuality_Name" },
            ["tooltip"] = { source = "How much work the view inside scopes and sights costs. All levels only draw the part of the world the lens shows. High: everything, every frame (rain and object outlines in the lens too). Mid: no rain particles or outlines inside the lens. Low: like Mid, but the lens picture is redrawn every other frame (can lag a little when turning fast).", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_pipQuality_Tooltip" },
        },
        ["pipScopes"] = {
            ["name"] = { source = "Picture-in-picture scopes and sights", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_pipScopes_Name" },
            ["tooltip"] = { source = "Scopes show their magnified view inside the scope's glass, and red dots / holo sights show the world clearly through their window with the lit reticle, while the rest of the screen, the gun and your hands stay normal. Renders the world a second time while aiming through an optic, so it costs some frame rate. Untick for the classic full-screen scope view. If it ever fails it switches itself off and the classic view is used.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_pipScopes_Tooltip" },
        },
        ["presence"] = {
            ["name"] = { source = "Physical weapon collision", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presence_Name" },
            ["tooltip"] = { source = "Your gun occupies real space: near walls, closed doors and windows, tall furniture and vehicles it slides back and rises into a compressed ready instead of passing through, and returns exactly to your sights when there is room again. Long rifles need more room than pistols. First and third person, hip and ADS. Visual and handling only (client side); shots still leave along your aim. Untick to switch the whole system off.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presence_Tooltip" },
        },
        ["presenceDebug"] = {
            ["name"] = { source = "Debug weapon collision (needs developer mode)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presenceDebug_Name" },
            ["tooltip"] = { source = "Shows the weapon's measured length, its rear, pivot and muzzle, the probe hit, the obstruction amount and the pose on screen, and logs state changes.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presenceDebug_Tooltip" },
        },
        ["presenceOthers"] = {
            ["name"] = { source = "Other players' guns collide too", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presenceOthers_Name" },
            ["tooltip"] = { source = "Other players' guns also give way at walls, doors and furniture on your screen. Worked out on your own game from what it already knows about them (no network traffic, nothing needed on the server); players who run this mod see yours the same way. Up to 12 nearest aiming players within 40 tiles.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presenceOthers_Tooltip" },
        },
        ["presenceSmoothing"] = {
            ["name"] = { source = "Collision smoothing", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presenceSmoothing_Name" },
            ["tooltip"] = { source = "Lower = snappier, higher = softer movement into and out of the compressed pose.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presenceSmoothing_Tooltip" },
        },
        ["presenceStart"] = {
            ["name"] = { source = "Collision start distance (cm)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presenceStart_Name" },
            ["tooltip"] = { source = "How far in front of an obstacle the muzzle starts giving way.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presenceStart_Tooltip" },
        },
        ["presenceStrength"] = {
            ["name"] = { source = "Compressed pose strength", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presenceStrength_Name" },
            ["tooltip"] = { source = "How far the gun pulls back and rises when it meets something.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_presenceStrength_Tooltip" },
        },
        ["recoilAmount"] = {
            ["name"] = { source = "Recoil amount", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_recoilAmount_Name" },
            ["tooltip"] = { source = "Scales the view climb and the visible gun kick.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_recoilAmount_Tooltip" },
        },
        ["rest"] = {
            ["name"] = { source = "Weapon rest and bipods", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_rest_Name" },
            ["tooltip"] = { source = "Rest the handguard on a table, counter, low wall, fence or window sill with the sights up, or go prone (Advanced Movement), and the sway settles; with a deployed bipod it all but stops and the recoil is halved.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_rest_Tooltip" },
        },
        ["scopeHud"] = {
            ["name"] = { source = "Show zoom and zero when changed", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_scopeHud_Name" },
            ["tooltip"] = { source = "A small readout in the lower right corner for a moment after you change the zoom or the zero.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_scopeHud_Tooltip" },
        },
        ["scopeSens"] = {
            ["name"] = { source = "Magnified scope sensitivity", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_scopeSens_Name" },
            ["tooltip"] = { source = "1.0 keeps the same feel per degree of view at every magnification.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_scopeSens_Tooltip" },
        },
        ["scopeZoom"] = {
            ["name"] = { source = "Scope zoom", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_scopeZoom_Name" },
            ["tooltip"] = { source = "Multiplies the zoom of 2x/4x/8x scopes. 1.0 = the scope's own number against Viewpoint's wide view; 1.5 = a 4x scope zooms 6x.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_scopeZoom_Tooltip" },
        },
        ["speed"] = {
            ["name"] = { source = "ADS transition speed", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_speed_Name" },
            ["tooltip"] = { source = "Multiplies every weapon's raise time (higher = faster).", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_speed_Tooltip" },
        },
        ["steady"] = {
            ["name"] = { source = "Steady aim (hold breath)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_steady_Name" },
            ["tooltip"] = { source = "With the sights fully up, hold the Steady aim key (Left Shift by default, in Options > Keybinds) to hold your breath: the sway almost stops for up to 5 seconds. Magnified scopes are only steadied; iron sights, red dots and holo sights also zoom in a little.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_steady_Tooltip" },
        },
        ["steadyZoom"] = {
            ["name"] = { source = "Iron sight / red dot zoom while steadying", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_steadyZoom_Name" },
            ["tooltip"] = { source = "Iron sights, red dots, holo sights and other unmagnified sights. 1.0 = no zoom.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_steadyZoom_Tooltip" },
        },
        ["sway"] = {
            ["name"] = { source = "Weapon sway", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_sway_Name" },
            ["tooltip"] = { source = "Breathing sway, affected by aiming skill, endurance, fatigue, panic, movement and weapon weight.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_sway_Tooltip" },
        },
        ["swayAmount"] = {
            ["name"] = { source = "Sway amount", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_swayAmount_Name" },
        },
        ["thirdAds"] = {
            ["name"] = { source = "ADS from third person switches to first person", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_thirdAds_Name" },
            ["tooltip"] = { source = "In third person, raising the sights switches to first person and lowering them switches back. Hip fire stays in third person.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_thirdAds_Tooltip" },
        },
        ["variableZoom"] = {
            ["name"] = { source = "Variable zoom on high-power scopes", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_variableZoom_Name" },
            ["tooltip"] = { source = "Scopes of 4x and up zoom in steps: an 8x goes 2x / 4x / 8x, a 6x 1.5x / 3x / 6x, a 4x 2x / 4x. Optics registered with their own zoom levels always use them.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_variableZoom_Tooltip" },
        },
        ["wheelZoom"] = {
            ["name"] = { source = "Mouse wheel changes scope zoom", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_wheelZoom_Name" },
            ["tooltip"] = { source = "While looking through a variable scope: wheel up zooms in, wheel down zooms out.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointADS_wheelZoom_Tooltip" },
        },
    },
    ["ProjectViewpointParkour"] = {
        ["dropKeyA"] = {
            ["name"] = { source = "Let go (1)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_dropKeyA_Name" },
            ["tooltip"] = { source = "Drops from a ledge or wall", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_dropKeyA_Tooltip" },
        },
        ["dropKeyB"] = {
            ["name"] = { source = "Let go (2)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_dropKeyB_Name" },
            ["tooltip"] = { source = "Drops from a ledge or wall", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_dropKeyB_Tooltip" },
        },
        ["frontKickKey"] = {
            ["name"] = { source = "Kick (on the ground)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_frontKickKey_Name" },
            ["tooltip"] = { source = "Press on the ground to kick what is in front of you", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_frontKickKey_Tooltip" },
        },
        ["jumpKey"] = {
            ["name"] = { source = "Jump / climb up / wall jump", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_jumpKey_Name" },
            ["tooltip"] = { source = "Jumps (Parkour's own jump, in Viewpoint's first and third person, when no jump mod is installed); climbs up from a ledge hang; kicks off a wall during a wallrun; jumps again in the air. With a jump mod installed, match its jump key", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_jumpKey_Tooltip" },
        },
        ["kickKey"] = {
            ["name"] = { source = "Drop kick (in the air)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_kickKey_Name" },
            ["tooltip"] = { source = "Press in mid-air to drop kick forward", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_kickKey_Tooltip" },
        },
        ["slideKey"] = {
            ["name"] = { source = "Slide (while sprinting)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_slideKey_Name" },
            ["tooltip"] = { source = "Press while sprinting. Also starts when crouch is toggled on from any other key", key = "UI_LaoYu_ModOptionsText_ProjectViewpointParkour_slideKey_Tooltip" },
        },
    },
    ["ProjectViewpointQOL"] = {
        ["additionalFeaturesAdvancedPlacement"] = {
            ["name"] = { source = "Advanced item placement", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesAdvancedPlacement_Name" },
            ["tooltip"] = { source = "Keep PAF-only continuous item placement, surface selection, traps and equipment. Native Viewpoint placement still handles basic items.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesAdvancedPlacement_Tooltip" },
        },
        ["additionalFeaturesConstruction"] = {
            ["name"] = { source = "Enable construction tools", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesConstruction_Name" },
            ["tooltip"] = { source = "Build floors, walls, fences and larger structures from Viewpoint with previews at your character's level.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesConstruction_Tooltip" },
        },
        ["additionalFeaturesDistance"] = {
            ["name"] = { source = "Furniture interaction distance", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesDistance_Name" },
            ["tooltip"] = { source = "Tiles. Set to 0 to remove this mod's distance limit; native requirements still apply.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesDistance_Tooltip" },
        },
        ["additionalFeaturesEnable"] = {
            ["name"] = { source = "Enable Additional Features", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesEnable_Name" },
            ["tooltip"] = { source = "Master switch for the experimental Additional Features sub-mod.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesEnable_Tooltip" },
        },
        ["additionalFeaturesEquipmentPlacement"] = {
            ["name"] = { source = "Generator and battery charger placement", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesEquipmentPlacement_Name" },
            ["tooltip"] = { source = "Keep PAF equipment placement for generators and car battery chargers.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesEquipmentPlacement_Tooltip" },
        },
        ["additionalFeaturesFurniture"] = {
            ["name"] = { source = "Enable furniture tools", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesFurniture_Name" },
            ["tooltip"] = { source = "Pick up, place, rotate, disassemble and repair furniture in Viewpoint.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesFurniture_Tooltip" },
        },
        ["additionalFeaturesFurnitureCancel"] = {
            ["name"] = { source = "Cancel", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesFurnitureCancel_Name" },
            ["tooltip"] = { source = "Cancel furniture or item placement. Default: right mouse button.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesFurnitureCancel_Tooltip" },
        },
        ["additionalFeaturesFurnitureConfirm"] = {
            ["name"] = { source = "Confirm", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesFurnitureConfirm_Name" },
            ["tooltip"] = { source = "Confirm furniture or item placement. Default: left mouse button.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesFurnitureConfirm_Tooltip" },
        },
        ["additionalFeaturesFurnitureCycle"] = {
            ["name"] = { source = "Cycle target", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesFurnitureCycle_Name" },
            ["tooltip"] = { source = "Cycle furniture or the item being placed. Default: X.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesFurnitureCycle_Tooltip" },
        },
        ["additionalFeaturesFurnitureRotate"] = {
            ["name"] = { source = "Rotate", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesFurnitureRotate_Name" },
            ["tooltip"] = { source = "Rotate furniture or the item being placed. Mouse wheel also works.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesFurnitureRotate_Tooltip" },
        },
        ["additionalFeaturesHintsConstruction"] = {
            ["name"] = { source = "Show construction helper", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesHintsConstruction_Name" },
            ["tooltip"] = { source = "Show the keybind helper window while constructing.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesHintsConstruction_Tooltip" },
        },
        ["additionalFeaturesHintsFurniture"] = {
            ["name"] = { source = "Show furniture helper", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesHintsFurniture_Name" },
            ["tooltip"] = { source = "Show the keybind helper window while using furniture tools.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesHintsFurniture_Tooltip" },
        },
        ["additionalFeaturesHintsItems"] = {
            ["name"] = { source = "Show item placement helper", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesHintsItems_Name" },
            ["tooltip"] = { source = "Show the keybind helper window while placing items, traps or equipment.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesHintsItems_Tooltip" },
        },
        ["additionalFeaturesNativeExtras"] = {
            ["name"] = { source = "Enable PAF equipment placement extras", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesNativeExtras_Name" },
            ["tooltip"] = { source = "Opt in to generator and car battery charger placement from the controller or crosshair.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesNativeExtras_Tooltip" },
        },
        ["additionalFeaturesPlaceAll"] = {
            ["name"] = { source = "Place All continuous placement", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesPlaceAll_Name" },
            ["tooltip"] = { source = "Allow holding the Place All key to place every selected item. Requires Advanced item placement.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesPlaceAll_Tooltip" },
        },
        ["additionalFeaturesPlacement"] = {
            ["name"] = { source = "Enable item and equipment placement", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesPlacement_Name" },
            ["tooltip"] = { source = "Place items on floors and surfaces, install equipment and place animal traps from Viewpoint.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesPlacement_Tooltip" },
        },
        ["additionalFeaturesPlacementPlaceAll"] = {
            ["name"] = { source = "Placement Place All", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesPlacementPlaceAll_Name" },
            ["tooltip"] = { source = "Hold to place every selected item. Default: Left Shift.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesPlacementPlaceAll_Tooltip" },
        },
        ["additionalFeaturesPlacementSurfaceNext"] = {
            ["name"] = { source = "Placement surface next", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesPlacementSurfaceNext_Name" },
            ["tooltip"] = { source = "Choose the next supporting surface. Default: ].", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesPlacementSurfaceNext_Tooltip" },
        },
        ["additionalFeaturesPlacementSurfacePrev"] = {
            ["name"] = { source = "Placement surface previous", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesPlacementSurfacePrev_Name" },
            ["tooltip"] = { source = "Choose the previous supporting surface. Default: [.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesPlacementSurfacePrev_Tooltip" },
        },
        ["additionalFeaturesSurfaceSelection"] = {
            ["name"] = { source = "Surface selection", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesSurfaceSelection_Name" },
            ["tooltip"] = { source = "Allow choosing a supporting surface with the surface previous and next keys. Requires Advanced item placement.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesSurfaceSelection_Tooltip" },
        },
        ["additionalFeaturesToolKey"] = {
            ["name"] = { source = "Furniture Tool hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesToolKey_Name" },
            ["tooltip"] = { source = "Optional key to open or close the native furniture tool. Unbound by default.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesToolKey_Tooltip" },
        },
        ["additionalFeaturesTrapPlacement"] = {
            ["name"] = { source = "Animal trap placement", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesTrapPlacement_Name" },
            ["tooltip"] = { source = "Keep PAF trap placement when Viewpoint does not provide it.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_additionalFeaturesTrapPlacement_Tooltip" },
        },
        ["ammoKey"] = {
            ["name"] = { source = "Ammo Unpack & Load Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_ammoKey_Name" },
            ["tooltip"] = { source = "Key to unpack ammo boxes/cartons or load magazines directly from containers. Shares the Item Action key (N) by default.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_ammoKey_Tooltip", alts = { { source = "Key to unpack ammo boxes/cartons or load magazines directly from containers. Shares the Item Action key (G) by default.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_ammoKey_legacy_Tooltip" }, } },
        },
        ["autoOpenDoors"] = {
            ["name"] = { source = "Auto-open doors & gates while jogging", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoOpenDoors_Name" },
            ["tooltip"] = { source = "When you jog or sprint into a closed, unlocked door or gate, open it and keep your momentum. Locked or barricaded doors still stop you.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoOpenDoors_Tooltip" },
        },
        ["autoWalkAltW"] = {
            ["name"] = { source = "Enable modifier + forward toggle shortcut", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoWalkAltW_Name" },
            ["tooltip"] = { source = "Allows pressing the configured modifier (default Right Alt) + forward key as an additional shortcut to toggle auto-walk. Left Alt is left free because it is the game's Sprint.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoWalkAltW_Tooltip" },
        },
        ["autoWalkKey"] = {
            ["name"] = { source = "Auto-Walk Toggle Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoWalkKey_Name" },
            ["tooltip"] = { source = "Key to toggle auto-walk on and off.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoWalkKey_Tooltip" },
        },
        ["autoWalkModifierKey"] = {
            ["name"] = { source = "Auto-Walk Shortcut Modifier", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoWalkModifierKey_Name" },
            ["tooltip"] = { source = "Modifier key held together with the forward key to toggle auto-walk (default Right Alt; Left Alt is the game's Sprint).", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoWalkModifierKey_Tooltip" },
        },
        ["autoWalkZombieRadius"] = {
            ["name"] = { source = "Zombie Slowdown Radius (tiles)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoWalkZombieRadius_Name" },
            ["tooltip"] = { source = "How close zombies must be for fast-forward to slow back to normal speed (default 10 tiles).", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoWalkZombieRadius_Tooltip" },
        },
        ["autoWalkZombieSafety"] = {
            ["name"] = { source = "Slow down near zombies", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoWalkZombieSafety_Name" },
            ["tooltip"] = { source = "While fast-forwarding (auto-walk or manual movement), zombies coming near drop the game speed back to normal until the area is clear. Radius is tunable with the slider below.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_autoWalkZombieSafety_Tooltip" },
        },
        ["classicCamera"] = {
            ["name"] = { source = "Classic camera (less sway)", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_classicCamera_Name" },
            ["tooltip"] = { source = "Removes the new follow-camera float, sets Viewpoint's Camera motion to Off (default Medium) and disables automatic shoulder swap. Your previous values are restored when turned off.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_classicCamera_Tooltip" },
        },
        ["closeWindowsOnManualLock"] = {
            ["name"] = { source = "Close windows when locking cursor", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_closeWindowsOnManualLock_Name" },
            ["tooltip"] = { source = "When the mouse cursor is unlocked, pressing a lock key (middle mouse or the Lock Cursor Hotkey below) also closes all open popup windows. Off by default: locking normally keeps your inventory and container panels open.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_closeWindowsOnManualLock_Tooltip" },
        },
        ["containerCraftKey"] = {
            ["name"] = { source = "Container Craft Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_containerCraftKey_Name" },
            ["tooltip"] = { source = "Key to open crafting with the highlighted item.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_containerCraftKey_Tooltip" },
        },
        ["containersKey"] = {
            ["name"] = { source = "All Containers Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_containersKey_Name" },
            ["tooltip"] = { source = "Tap to toggle between the aimed container and every container within reach; hold to store all (default [).", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_containersKey_Tooltip" },
        },
        ["disableCameraEffects"] = {
            ["name"] = { source = "Disable extra camera effects", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_disableCameraEffects_Name" },
            ["tooltip"] = { source = "Removes Viewpoint's reaction camera moves: the bite push-in and wobble, the knockdown dip, the death cam and the climb/getup shifts. Viewpoint's own Camera motion setting still covers shake and weapon kick.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_disableCameraEffects_Tooltip" },
        },
        ["eatAllKey"] = {
            ["name"] = { source = "Eat / Drink Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_eatAllKey_Name" },
            ["tooltip"] = { source = "Key to smoke or take pills instantly, or to open a portion chooser (Quarter / Half / All) for food and drinks from a container or floor loot.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_eatAllKey_Tooltip" },
        },
        ["enableAmmoHotkey"] = {
            ["name"] = { source = "Enable Container Ammo Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableAmmoHotkey_Name" },
            ["tooltip"] = { source = "When looking at ammo boxes, cartons, magazines, or loose rounds in a container or floor loot, adds unpack/load prompts to Viewpoint's hint bar.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableAmmoHotkey_Tooltip" },
        },
        ["enableAutoWalk"] = {
            ["name"] = { source = "Enable Hands-Free Auto-Walk", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableAutoWalk_Name" },
            ["tooltip"] = { source = "Allows toggling hands-free forward walking with first-person mouse steering and instant safety disengagement.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableAutoWalk_Tooltip" },
        },
        ["enableContainerCraftHotkey"] = {
            ["name"] = { source = "Enable Container Craft Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableContainerCraftHotkey_Name" },
            ["tooltip"] = { source = "When looking at an item in a container or floor loot that can be used in craft recipes, adds a Craft prompt to open the recipe list.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableContainerCraftHotkey_Tooltip" },
        },
        ["enableContainersHotkey"] = {
            ["name"] = { source = "Enable all-containers hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableContainersHotkey_Name" },
            ["tooltip"] = { source = "While looking at a container, press the All Containers key to show the loot from every container within reach (like the vanilla loot window). Tap to toggle; hold to store your inventory into the open or aimed container.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableContainersHotkey_Tooltip" },
        },
        ["enableEatHotkey"] = {
            ["name"] = { source = "Enable Container Eat & Drink Hotkeys", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableEatHotkey_Name" },
            ["tooltip"] = { source = "When looking at edible food, drinks, pills, or smokables in a container or floor loot, adds consume prompts to Viewpoint's hint bar. Food and drinks open a portion chooser.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableEatHotkey_Tooltip" },
        },
        ["enableEquipChooser"] = {
            ["name"] = { source = "Show equip location chooser", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableEquipChooser_Name" },
            ["tooltip"] = { source = "Open a chooser instead of equipping to the default spot: multi-slot clothing and attachments (back, belt, holster, fanny pack front/back, hood up/down, ...), and primary/secondary hand placement for weapons, tools and bags.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableEquipChooser_Tooltip" },
        },
        ["enableEquipHotkey"] = {
            ["name"] = { source = "Enable Container Equip Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableEquipHotkey_Name" },
            ["tooltip"] = { source = "When looking at an equippable item in a container or floor loot, adds an Equip prompt and allows 1-key equipping.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableEquipHotkey_Tooltip" },
        },
        ["enableFirstAidHUD"] = {
            ["name"] = { source = "Enable On-Screen Injury Alert Prompt", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableFirstAidHUD_Name", alts = { { source = "Enable On-Screen Injury Alert Prompt", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableFirstAidHUD_legacy_Name" }, } },
            ["tooltip"] = { source = "Displays an on-screen prompt ('Press N to bandage [body part]') when injured and carrying medical supplies in inventory.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableFirstAidHUD_Tooltip", alts = { { source = "Displays an on-screen prompt ('Press U to bandage [body part]') when injured and carrying medical supplies in inventory.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableFirstAidHUD_legacy_Tooltip" }, } },
        },
        ["enableFirstAidHotkey"] = {
            ["name"] = { source = "Enable First-Aid Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableFirstAidHotkey_Name" },
            ["tooltip"] = { source = "When looking at bandages, disinfectants, or suture needles in a container, or when carrying them while injured, enables quick 1-key treatment.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableFirstAidHotkey_Tooltip" },
        },
        ["enableHotbarWheel"] = {
            ["name"] = { source = "Enable Modifier + Mouse Wheel Hotbar Cycling", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableHotbarWheel_Name" },
            ["tooltip"] = { source = "Hold the configured modifier key (default Shift) and scroll the mouse wheel to cycle equipping attached weapons/items from your hotbar.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableHotbarWheel_Tooltip" },
        },
        ["enableLootMenuToggle"] = {
            ["name"] = { source = "Enable loot menu toggle hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableLootMenuToggle_Name" },
            ["tooltip"] = { source = "Press the Toggle Loot Menu key to instantly hide or show Viewpoint's crosshair loot menu. Useful to stop hover popups and stutter while running through the open or passing through buildings. Syncs with Viewpoint's own 'Show the loot menu' option.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableLootMenuToggle_Tooltip" },
        },
        ["enableMouseWheelZoom"] = {
            ["name"] = { source = "Enable FOV Camera Zoom", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableMouseWheelZoom_Name" },
            ["tooltip"] = { source = "Scroll mouse wheel to adjust FOV zoom independently in first-person and third-person modes without switching perspectives. Auto-suppressed on containers and menus.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableMouseWheelZoom_Tooltip" },
        },
        ["enableNotifications"] = {
            ["name"] = { source = "On-screen notifications", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableNotifications_Name" },
            ["tooltip"] = { source = "Show popup messages for auto-walk, loot menu, zombie slowdown, moved keybinds and bridge warnings. The injury alert HUD has its own toggle.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableNotifications_Tooltip" },
        },
        ["enableReadHotkey"] = {
            ["name"] = { source = "Enable Container Read Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableReadHotkey_Name" },
            ["tooltip"] = { source = "When looking at readable books, skill books, or magazines in a container or floor loot, adds a Read prompt and allows 1-key reading.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableReadHotkey_Tooltip" },
        },
        ["enableStoreAllHotkey"] = {
            ["name"] = { source = "Enable store-all hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableStoreAllHotkey_Name" },
            ["tooltip"] = { source = "Send everything from your inventory into the open loot window's container, or into the container you are aiming at with Viewpoint's crosshair. Hold the All Containers key, or press the Store All key if you bind one.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableStoreAllHotkey_Tooltip" },
        },
        ["enableTakeChooser"] = {
            ["name"] = { source = "Enable loot destination hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableTakeChooser_Name" },
            ["tooltip"] = { source = "Press the Choose Loot Destination key while looting (Viewpoint crosshair or the loot window) to pick where grabbed/looted items go: your inventory or a specific equipped bag. The current destination is shown in the loot hint.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableTakeChooser_Tooltip" },
        },
        ["enableThirdPersonZoom"] = {
            ["name"] = { source = "Enable 3rd-person camera zoom", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableThirdPersonZoom_Name" },
            ["tooltip"] = { source = "In third person, scroll the mouse wheel to move the camera in and out. Zooming all the way in switches seamlessly to first person. Works on foot and in vehicles.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_enableThirdPersonZoom_Tooltip" },
        },
        ["equipKey"] = {
            ["name"] = { source = "Equip Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_equipKey_Name" },
            ["tooltip"] = { source = "Key to equip the highlighted item directly from containers.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_equipKey_Tooltip" },
        },
        ["fastForwardKeepAlive"] = {
            ["name"] = { source = "Keep fast-forward while auto-walking", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_fastForwardKeepAlive_Name" },
            ["tooltip"] = { source = "Keeps your chosen fast-forward speed while auto-walking. Manual movement and Shift/Sprint drop back to normal, like vanilla. The zombie safety above still applies.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_fastForwardKeepAlive_Tooltip" },
        },
        ["fastForwardWhileMoving"] = {
            ["name"] = { source = "Keep fast-forward during manual movement", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_fastForwardWhileMoving_Name" },
            ["tooltip"] = { source = "While fast-forwarding, keep the speed while walking, running, turning or sprinting. WASD and Shift/Sprint no longer drop back to normal speed. Requires the keep-alive option above; the zombie safety above still applies.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_fastForwardWhileMoving_Tooltip" },
        },
        ["firstAidKey"] = {
            ["name"] = { source = "First-Aid Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_firstAidKey_Name" },
            ["tooltip"] = { source = "Key to apply first aid (bandage, disinfect, suture) directly from containers or inventory. Shares the Item Action key (N) by default.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_firstAidKey_Tooltip", alts = { { source = "Key to apply first aid (bandage, disinfect, suture) directly from containers or inventory. Shares the Item Action key (G) by default.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_firstAidKey_legacy_Tooltip" }, } },
        },
        ["hotbarCycleWhileRunning"] = {
            ["name"] = { source = "Cycle Hotbar While Running", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_hotbarCycleWhileRunning_Name" },
            ["tooltip"] = { source = "Allow modifier + wheel to equip hotbar items mid-sprint. Off restores vanilla behavior, where running cancels the equip.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_hotbarCycleWhileRunning_Tooltip" },
        },
        ["hotbarModifierKey"] = {
            ["name"] = { source = "Hotbar Cycle Modifier", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_hotbarModifierKey_Name" },
            ["tooltip"] = { source = "Modifier key held while scrolling the mouse wheel to cycle hotbar items (default Shift).", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_hotbarModifierKey_Tooltip" },
        },
        ["invertHotbarScroll"] = {
            ["name"] = { source = "Invert Hotbar Cycle Direction", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_invertHotbarScroll_Name" },
            ["tooltip"] = { source = "Inverts scroll wheel direction when cycling hotbar items.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_invertHotbarScroll_Tooltip" },
        },
        ["invertZoom"] = {
            ["name"] = { source = "Invert Zoom Scroll Direction", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_invertZoom_Name" },
            ["tooltip"] = { source = "Inverts the scroll wheel direction for camera zoom (Wheel Up = Zoom Out instead of Zoom In).", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_invertZoom_Tooltip" },
        },
        ["lockCursorKey"] = {
            ["name"] = { source = "Lock Cursor Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_lockCursorKey_Name" },
            ["tooltip"] = { source = "Optional extra key to lock the cursor to camera look (and close popups if the option above is enabled). Middle mouse always works. Unbound by default.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_lockCursorKey_Tooltip" },
        },
        ["lockOnClose"] = {
            ["name"] = { source = "Lock mouse when menus & windows close", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_lockOnClose_Name", alts = { { source = "Auto-lock mouse on inventory close", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_lockOnClose_legacy_Name" }, } },
            ["tooltip"] = { source = "Locks the mouse cursor back to camera look when the last QOL-managed window, device, radial or context menu closes. Applies to keyboard/mouse input; controller mode keeps native Viewpoint cursor handling.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_lockOnClose_Tooltip", alts = { { source = "Automatically locks the mouse cursor back to camera look when inventory is closed.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_lockOnClose_legacy_Tooltip" }, } },
        },
        ["lootCycleKey"] = {
            ["name"] = { source = "Choose Loot Destination Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_lootCycleKey_Name" },
            ["tooltip"] = { source = "Key to choose where grabbed/looted items go (inventory or an equipped bag) while looting.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_lootCycleKey_Tooltip" },
        },
        ["lootMenuToggleKey"] = {
            ["name"] = { source = "Toggle Loot Menu Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_lootMenuToggleKey_Name" },
            ["tooltip"] = { source = "Key to hide or show Viewpoint's crosshair loot menu.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_lootMenuToggleKey_Tooltip" },
        },
        ["paniniFirstPersonOnly"] = {
            ["name"] = { source = "Panini projection in first person only", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_paniniFirstPersonOnly_Name" },
            ["tooltip"] = { source = "Turns Viewpoint's Panini projection off in third person; first person keeps your Panini setting and strength.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_paniniFirstPersonOnly_Tooltip" },
        },
        ["readKey"] = {
            ["name"] = { source = "Read Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_readKey_Name" },
            ["tooltip"] = { source = "Key to read the highlighted literature directly from containers.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_readKey_Tooltip" },
        },
        ["smoothThirdPersonZoom"] = {
            ["name"] = { source = "Smooth 3rd-person zoom", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_smoothThirdPersonZoom_Name" },
            ["tooltip"] = { source = "Eases the third-person camera in and out instead of stepping instantly.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_smoothThirdPersonZoom_Tooltip" },
        },
        ["storeAllKey"] = {
            ["name"] = { source = "Store All Hotkey", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_storeAllKey_Name" },
            ["tooltip"] = { source = "Optional dedicated Store All key (unbound by default; hold the All Containers key instead).", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_storeAllKey_Tooltip" },
        },
        ["strafeNormalPace"] = {
            ["name"] = { source = "Slower strafe walking pace", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_strafeNormalPace_Name", alts = { { source = "Normal walking speed while strafing", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_strafeNormalPace_legacy_Name" }, } },
            ["tooltip"] = { source = "When Third-person strafing is on, this keeps the slower strafe walking pace. Turn it off to remove this pace adjustment.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_strafeNormalPace_Tooltip", alts = { { source = "When Third-person strafing is on, walk at normal pace instead of the slower strafe animation.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_strafeNormalPace_legacy_Tooltip" }, } },
        },
        ["takeAllSkipFavorites"] = {
            ["name"] = { source = "Protect favorites on Loot All", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_takeAllSkipFavorites_Name" },
            ["tooltip"] = { source = "Viewpoint's Loot All (and the loot window's Loot all) skips items marked as favorites.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_takeAllSkipFavorites_Tooltip" },
        },
        ["takeAllSkipKeys"] = {
            ["name"] = { source = "Protect keys on Loot All", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_takeAllSkipKeys_Name" },
            ["tooltip"] = { source = "Viewpoint's Loot All (and the loot window's Loot all) skips key rings and keys.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_takeAllSkipKeys_Tooltip" },
        },
        ["thirdPersonStrafe"] = {
            ["name"] = { source = "Third-person strafing", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_thirdPersonStrafe_Name" },
            ["tooltip"] = { source = "Honor Viewpoint's Strafe movement setting in third person. Viewpoint forces turn-to-move there by design; enable to strafe and backpedal in 3rd person with the character turning with the camera, like in 1st.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_thirdPersonStrafe_Tooltip" },
        },
        ["thirdPersonZoomStep"] = {
            ["name"] = { source = "3rd-Person Zoom Step", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_thirdPersonZoomStep_Name" },
            ["tooltip"] = { source = "How much each mouse wheel notch zooms the third-person camera.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_thirdPersonZoomStep_Tooltip" },
        },
        ["uncollapseOnTab"] = {
            ["name"] = { source = "Auto-uncollapse inventory on Tab", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_uncollapseOnTab_Name" },
            ["tooltip"] = { source = "Automatically expands collapsed inventory windows when pressing Tab.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_uncollapseOnTab_Tooltip" },
        },
        ["unlockOnDevice"] = {
            ["name"] = { source = "Unlock mouse on appliances, devices & popups", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_unlockOnDevice_Name" },
            ["tooltip"] = { source = "Automatically frees the mouse cursor when interacting with ovens, stoves, microwaves, televisions, radios, context menus, vehicle mechanics, and modal dialogs.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_unlockOnDevice_Tooltip" },
        },
        ["unlockOnOpen"] = {
            ["name"] = { source = "Unlock mouse on inventory open", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_unlockOnOpen_Name" },
            ["tooltip"] = { source = "Automatically frees the mouse cursor when opening player inventory or loot.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_unlockOnOpen_Tooltip" },
        },
        ["unlockOnRadial"] = {
            ["name"] = { source = "Unlock mouse on radial menus", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_unlockOnRadial_Name" },
            ["tooltip"] = { source = "Automatically frees the mouse cursor when opening radial menus (such as vehicle menu 'V', emote wheel 'Q', firearm menu 'R', or light source menu 'F').", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_unlockOnRadial_Tooltip" },
        },
        ["watchLoot"] = {
            ["name"] = { source = "Include loot container window", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_watchLoot_Name" },
            ["tooltip"] = { source = "Keeps the mouse unlocked while either player inventory or loot container window is open.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_watchLoot_Tooltip" },
        },
        ["zoomFovModifierKey"] = {
            ["name"] = { source = "FOV Zoom Modifier", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_zoomFovModifierKey_Name" },
            ["tooltip"] = { source = "Hold this key and scroll the mouse wheel to adjust FOV instead of zooming the camera (default CTRL).", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_zoomFovModifierKey_Tooltip" },
        },
        ["zoomStep"] = {
            ["name"] = { source = "Zoom Step", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_zoomStep_Name" },
            ["tooltip"] = { source = "How much each mouse wheel notch changes the camera FOV.", key = "UI_LaoYu_ModOptionsText_ProjectViewpointQOL_zoomStep_Tooltip" },
        },
    },
    ["VPInterface"] = {
        ["compactUI"] = {
            ["name"] = { source = "Compact screens", key = "UI_LaoYu_ModOptionsText_VPInterface_compactUI_Name" },
            ["tooltip"] = { source = "Smaller tiles, rows and side rail on the inventory and other screens, and no help line.", key = "UI_LaoYu_ModOptionsText_VPInterface_compactUI_Tooltip" },
        },
        ["cursorHome"] = {
            ["name"] = { source = "Hide the cursor again when a screen closes", key = "UI_LaoYu_ModOptionsText_VPInterface_cursorHome_Name" },
            ["tooltip"] = { source = "Closing the inventory or another screen of this interface hands the mouse straight back to looking around, with no cursor left on screen. A cursor you freed yourself with Viewpoint's cursor key is left alone, and this stands down while Project Viewpoint QOL is loaded, since that mod does the same thing.", key = "UI_LaoYu_ModOptionsText_VPInterface_cursorHome_Tooltip" },
        },
        ["debugWords"] = {
            ["name"] = { source = "Debug words (comma separated)", key = "UI_LaoYu_ModOptionsText_VPInterface_debugWords_Name" },
            ["tooltip"] = { source = "Case-sensitive fragments. An entry is hidden when its label contains any of them.", key = "UI_LaoYu_ModOptionsText_VPInterface_debugWords_Tooltip" },
        },
        ["enabled"] = {
            ["name"] = { source = "Viewpoint interface on", key = "UI_LaoYu_ModOptionsText_VPInterface_enabled_Name" },
            ["tooltip"] = { source = "Prompts and the action menu on what you aim at, while Viewpoint's first or third person view is on.", key = "UI_LaoYu_ModOptionsText_VPInterface_enabled_Tooltip" },
        },
        ["fenceClimb"] = {
            ["name"] = { source = "Climb over fences from the aim list", key = "UI_LaoYu_ModOptionsText_VPInterface_fenceClimb_Name" },
            ["tooltip"] = { source = "The game never puts Climb over in its right-click menu - a fence is hopped by the Interact key instead - so a fence read from that menu offered only Dismantle, and a tap of Interact took it apart. This lists Climb over on a fence or low wall you can get over, using the game's own action.", key = "UI_LaoYu_ModOptionsText_VPInterface_fenceClimb_Tooltip" },
        },
        ["freeCursorWindows"] = {
            ["name"] = { source = "Free the cursor for other mods' windows", key = "UI_LaoYu_ModOptionsText_VPInterface_freeCursorWindows_Name" },
            ["tooltip"] = { source = "In first or third person, a window another mod opens frees the mouse cursor while it is open, so it can be used; mouse-look comes back when it closes.", key = "UI_LaoYu_ModOptionsText_VPInterface_freeCursorWindows_Tooltip" },
        },
        ["grabCorpse"] = {
            ["name"] = { source = "Grab corpse on bodies", key = "UI_LaoYu_ModOptionsText_VPInterface_grabCorpse_Name" },
            ["tooltip"] = { source = "Aiming at a body offers Grab Corpse (and Drop Corpse while you carry one), through the game's own action.", key = "UI_LaoYu_ModOptionsText_VPInterface_grabCorpse_Tooltip" },
        },
        ["hideDebug"] = {
            ["name"] = { source = "Hide debug entries from other mods", key = "UI_LaoYu_ModOptionsText_VPInterface_hideDebug_Name" },
            ["tooltip"] = { source = "Entries whose label contains one of the words below are left out of the aim list (some mods put debug lines in the right-click menu).", key = "UI_LaoYu_ModOptionsText_VPInterface_hideDebug_Tooltip" },
        },
        ["hideVanillaHud"] = {
            ["name"] = { source = "Hide the vanilla HUD", key = "UI_LaoYu_ModOptionsText_VPInterface_hideVanillaHud_Name" },
            ["tooltip"] = { source = "In first or third person, hides the isometric game's left sidebar, inventory and loot windows, moodles and hotbar; the Viewpoint interface replaces them. Their keys keep working. The minimap, vehicle dashboard, clock and speed controls stay.", key = "UI_LaoYu_ModOptionsText_VPInterface_hideVanillaHud_Tooltip" },
        },
        ["holdTime"] = {
            ["name"] = { source = "Hold for the action menu (seconds)", key = "UI_LaoYu_ModOptionsText_VPInterface_holdTime_Name" },
            ["tooltip"] = { source = "How long Interact must be held before the action menu opens (hold style), or the full inventory opens from quick loot.", key = "UI_LaoYu_ModOptionsText_VPInterface_holdTime_Tooltip" },
        },
        ["hotbarHud"] = {
            ["name"] = { source = "Viewpoint hotbar", key = "UI_LaoYu_ModOptionsText_VPInterface_hotbarHud_Name" },
            ["tooltip"] = { source = "Draws the game's hotbar in the Viewpoint style (same slots and keys). Off: the vanilla hotbar (unless the vanilla HUD is hidden).", key = "UI_LaoYu_ModOptionsText_VPInterface_hotbarHud_Tooltip" },
        },
        ["hudLayout"] = {
            ["name"] = { source = "Movable HUD", key = "UI_LaoYu_ModOptionsText_VPInterface_hudLayout_Name" },
            ["tooltip"] = { source = "Press the HUD layout key (Options > Keybinds > Viewpoint Interface, default Home) in first or third person: the cursor is freed, drag the status readout, stamina/health bars, firearm readout, hotbar, PvP and search readouts where you want them, right-click one to hide or show it, R puts everything back, L locks moving. Esc or the key again saves. Saved per screen resolution.", key = "UI_LaoYu_ModOptionsText_VPInterface_hudLayout_Tooltip" },
        },
        ["hudReset"] = {
            ["name"] = { source = "Reset HUD layout", key = "UI_LaoYu_ModOptionsText_VPInterface_hudReset_Name" },
            ["tooltip"] = { source = "Puts every HUD piece back where the interface draws it and shows them all.", key = "UI_LaoYu_ModOptionsText_VPInterface_hudReset_Tooltip" },
        },
        ["interactStyle"] = {
            ["name"] = { source = "Interaction style", key = "UI_LaoYu_ModOptionsText_VPInterface_interactStyle_Name" },
            ["tooltip"] = { source = "Scroll: everything you can do with what you aim at is listed under the crosshair; the mouse wheel picks, Interact does it. Hold: tap Interact for the main action, hold it for the list. Vanilla: Viewpoint's and the game's own interaction, with no prompt or list from this add-on (the rest of the interface stays).", key = "UI_LaoYu_ModOptionsText_VPInterface_interactStyle_Tooltip" },
        },
        ["itemTileSize"] = {
            ["name"] = { source = "Inventory item size", key = "UI_LaoYu_ModOptionsText_VPInterface_itemTileSize_Name" },
            ["tooltip"] = { source = "Small: icons only, many items at once (hover for the name and stats). Medium: icon and name. Large: bigger icon and name.", key = "UI_LaoYu_ModOptionsText_VPInterface_itemTileSize_Tooltip" },
        },
        ["jiggleDoors"] = {
            ["name"] = { source = "Jiggle locked doors", key = "UI_LaoYu_ModOptionsText_VPInterface_jiggleDoors_Name" },
            ["tooltip"] = { source = "A locked door offers Jiggle lock: the character tries the handle exactly as in the isometric game.", key = "UI_LaoYu_ModOptionsText_VPInterface_jiggleDoors_Tooltip" },
        },
        ["keepMoodles"] = {
            ["name"] = { source = "Keep the game's moodles", key = "UI_LaoYu_ModOptionsText_VPInterface_keepMoodles_Name" },
            ["tooltip"] = { source = "Leaves the game's moodle column on screen in first or third person (for moodle mods).", key = "UI_LaoYu_ModOptionsText_VPInterface_keepMoodles_Tooltip" },
        },
        ["keepSidebar"] = {
            ["name"] = { source = "Keep the left sidebar", key = "UI_LaoYu_ModOptionsText_VPInterface_keepSidebar_Name" },
            ["tooltip"] = { source = "Leaves the game's left sidebar on screen in first or third person, with any buttons other mods add to it.", key = "UI_LaoYu_ModOptionsText_VPInterface_keepSidebar_Tooltip" },
        },
        ["legacyFallback"] = {
            ["name"] = { source = "Allow legacy UI", key = "UI_LaoYu_ModOptionsText_VPInterface_legacyFallback_Name" },
            ["tooltip"] = { source = "Diagnostics only: Viewpoint's loot panel, the game's Interact key and the vanilla windows' keys work as if this add-on were absent.", key = "UI_LaoYu_ModOptionsText_VPInterface_legacyFallback_Tooltip" },
        },
        ["logLevel"] = {
            ["name"] = { source = "Console log", key = "UI_LaoYu_ModOptionsText_VPInterface_logLevel_Name" },
            ["tooltip"] = { source = "How much the add-on writes to console.txt.", key = "UI_LaoYu_ModOptionsText_VPInterface_logLevel_Tooltip" },
        },
        ["lootBag"] = {
            ["name"] = { source = "Preferred loot bag", key = "UI_LaoYu_ModOptionsText_VPInterface_lootBag_Name" },
            ["tooltip"] = { source = "Press the Cycle loot bag key (Options > Keybinds > Viewpoint Interface) to choose which worn bag quick loot, Take all and moves to your inventory fill first. Press again to cycle; the choice is remembered per character.", key = "UI_LaoYu_ModOptionsText_VPInterface_lootBag_Tooltip" },
        },
        ["lootIntoBags"] = {
            ["name"] = { source = "Loot into worn bags first", key = "UI_LaoYu_ModOptionsText_VPInterface_lootIntoBags_Name" },
            ["tooltip"] = { source = "Items you take from containers, bodies and the floor (quick loot, Take all, moving them to your inventory) go into the bags and clothing containers you wear first, biggest first, while they have room; the rest goes to your main inventory. Dropping onto a particular bag or container still puts them exactly there.", key = "UI_LaoYu_ModOptionsText_VPInterface_lootIntoBags_Tooltip" },
        },
        ["moveableActions"] = {
            ["name"] = { source = "Furniture actions in the aim list", key = "UI_LaoYu_ModOptionsText_VPInterface_moveableActions_Name" },
            ["tooltip"] = { source = "Aiming at furniture offers Pick up, Rotate, Repair and Disassemble, each through the game's own furniture cursor. Off: those four entries are left out and furniture keeps only its other entries (the prompt still names it). Nothing else in the interface opens that cursor, so with this off furniture cannot be moved, turned, mended or taken apart in first or third person.", key = "UI_LaoYu_ModOptionsText_VPInterface_moveableActions_Tooltip" },
        },
        ["moveablePickup"] = {
            ["name"] = { source = "Pick up furniture in the aim list", key = "UI_LaoYu_ModOptionsText_VPInterface_moveablePickup_Name" },
            ["tooltip"] = { source = "Lists Pick up on the furniture you aim at. Off: it is left out, and Rotate, Repair and Disassemble stay. Furniture sits in the same list as doors, windows and containers, so turn this off if a mistimed Interact keeps walking off with the sofa - a key can be bound to Pick up instead under Options > Keybinds > Viewpoint Interface.", key = "UI_LaoYu_ModOptionsText_VPInterface_moveablePickup_Tooltip" },
        },
        ["moveableRotate"] = {
            ["name"] = { source = "Rotate furniture in the aim list", key = "UI_LaoYu_ModOptionsText_VPInterface_moveableRotate_Name" },
            ["tooltip"] = { source = "Lists Rotate on the furniture you aim at, when the game would really turn that piece where it stands. Off: it is left out and the other entries stay; a key can be bound to Rotate instead under Options > Keybinds > Viewpoint Interface.", key = "UI_LaoYu_ModOptionsText_VPInterface_moveableRotate_Tooltip" },
        },
        ["nestedLoot"] = {
            ["name"] = { source = "Open containers inside containers", key = "UI_LaoYu_ModOptionsText_VPInterface_nestedLoot_Name" },
            ["tooltip"] = { source = "Single player: a toolbox, bag or crate sitting in a shelf, counter, car seat or on a body is listed under it and opens where it is, the way a bag on the floor already does. Locked containers stay shut. On a server the game does not allow reaching into them, so there they are not listed.", key = "UI_LaoYu_ModOptionsText_VPInterface_nestedLoot_Tooltip" },
        },
        ["progressHud"] = {
            ["name"] = { source = "Action progress", key = "UI_LaoYu_ModOptionsText_VPInterface_progressHud_Name" },
            ["tooltip"] = { source = "A slim bar under the crosshair while an action you started runs.", key = "UI_LaoYu_ModOptionsText_VPInterface_progressHud_Tooltip" },
        },
        ["promptWhenUIHidden"] = {
            ["name"] = { source = "Keep the aim prompt when the UI is hidden", key = "UI_LaoYu_ModOptionsText_VPInterface_promptWhenUIHidden_Name" },
            ["tooltip"] = { source = "The game's Toggle UI key hides the whole interface, this add-on's prompt with it, so a clean screen also means you cannot loot or open a door. With this on the prompt, action list, reticle, progress bar and quick loot stay up while everything else goes; the HUD readouts and the inventory and other screens still need the UI shown.", key = "UI_LaoYu_ModOptionsText_VPInterface_promptWhenUIHidden_Tooltip" },
        },
        ["pvpHud"] = {
            ["name"] = { source = "PvP safety and war readout", key = "UI_LaoYu_ModOptionsText_VPInterface_pvpHud_Name" },
            ["tooltip"] = { source = "On servers: your PvP safety state (green off, red on), non-PvP zones, the toggle countdown and cooldown, and the nearest safehouse war, top right under the clock. The sidebar's safety button is hidden in first or third person; its key still works.", key = "UI_LaoYu_ModOptionsText_VPInterface_pvpHud_Tooltip" },
        },
        ["quickLoot"] = {
            ["name"] = { source = "Quick loot", key = "UI_LaoYu_ModOptionsText_VPInterface_quickLoot_Name" },
            ["tooltip"] = { source = "Aiming at a container or a body lists what is in it beside the crosshair: the wheel picks, a tap of Interact takes it, holding Interact opens the full inventory. Off: the prompt opens the inventory as before.", key = "UI_LaoYu_ModOptionsText_VPInterface_quickLoot_Tooltip" },
        },
        ["radialMouse"] = {
            ["name"] = { source = "Radial menus follow the mouse", key = "UI_LaoYu_ModOptionsText_VPInterface_radialMouse_Name" },
            ["tooltip"] = { source = "In first or third person, radial menus (vehicle V menu, emotes, firearm...) are steered by moving the mouse, with no cursor and the camera held still; click picks the highlighted slice.", key = "UI_LaoYu_ModOptionsText_VPInterface_radialMouse_Tooltip" },
        },
        ["refreshFix"] = {
            ["name"] = { source = "Refresh the inventory on item changes", key = "UI_LaoYu_ModOptionsText_VPInterface_refreshFix_Name" },
            ["tooltip"] = { source = "The lists rebuild when any item changes (washing, repairing, reloading, changing clothes), on clothing changes and every second while open. Also keeps the rows in step after swapping equipped items.", key = "UI_LaoYu_ModOptionsText_VPInterface_refreshFix_Tooltip" },
        },
        ["searchAllBodies"] = {
            ["name"] = { source = "Search all bodies on a tile", key = "UI_LaoYu_ModOptionsText_VPInterface_searchAllBodies_Name" },
            ["tooltip"] = { source = "When several corpses lie on the same tile, one entry opens every body's inventory at once instead of only the one under the crosshair.", key = "UI_LaoYu_ModOptionsText_VPInterface_searchAllBodies_Tooltip" },
        },
        ["selectAll"] = {
            ["name"] = { source = "Ctrl+A selects everything", key = "UI_LaoYu_ModOptionsText_VPInterface_selectAll_Name" },
            ["tooltip"] = { source = "In the inventory, Ctrl+A selects every item on the side you last clicked (then the drop key drops, Ctrl+drag moves, right-click acts on all).", key = "UI_LaoYu_ModOptionsText_VPInterface_selectAll_Tooltip" },
        },
        ["showMinimap"] = {
            ["name"] = { source = "Show the minimap", key = "UI_LaoYu_ModOptionsText_VPInterface_showMinimap_Name" },
            ["tooltip"] = { source = "Opens the game's minimap when first or third person comes on (the sidebar button that normally opens it is hidden). Close it from the minimap itself; it closes again in isometric view. Needs the server's Allow Mini-Map sandbox option.", key = "UI_LaoYu_ModOptionsText_VPInterface_showMinimap_Tooltip" },
        },
        ["showPrompt"] = {
            ["name"] = { source = "Interaction prompt", key = "UI_LaoYu_ModOptionsText_VPInterface_showPrompt_Name" },
            ["tooltip"] = { source = "The short [E] line under the crosshair.", key = "UI_LaoYu_ModOptionsText_VPInterface_showPrompt_Tooltip" },
        },
        ["showReticle"] = {
            ["name"] = { source = "Interaction reticle", key = "UI_LaoYu_ModOptionsText_VPInterface_showReticle_Name" },
            ["tooltip"] = { source = "Corner marks round the crosshair while you aim at something you can use.", key = "UI_LaoYu_ModOptionsText_VPInterface_showReticle_Tooltip" },
        },
        ["smartPrimary"] = {
            ["name"] = { source = "Doors, windows and vehicles win the tap action", key = "UI_LaoYu_ModOptionsText_VPInterface_smartPrimary_Name" },
            ["tooltip"] = { source = "When Open/Close Door, Open/Close Window, Climb through/over, Remove broken glass or Enter Vehicle is in the list, a tap of Interact does that, never Build, Disassemble or Dismantle. The full list is unchanged.", key = "UI_LaoYu_ModOptionsText_VPInterface_smartPrimary_Tooltip" },
        },
        ["statusHud"] = {
            ["name"] = { source = "Status readout", key = "UI_LaoYu_ModOptionsText_VPInterface_statusHud_Name" },
            ["tooltip"] = { source = "Your moodles, bottom left. With the vanilla HUD hidden it lists every active moodle; otherwise only the urgent ones from level 2.", key = "UI_LaoYu_ModOptionsText_VPInterface_statusHud_Tooltip" },
        },
        ["styleChat"] = {
            ["name"] = { source = "Viewpoint-style chat", key = "UI_LaoYu_ModOptionsText_VPInterface_styleChat_Name" },
            ["tooltip"] = { source = "In first or third person, draws the game's chat box in the Viewpoint colours. Tabs, commands, fading and its buttons work as before.", key = "UI_LaoYu_ModOptionsText_VPInterface_styleChat_Tooltip" },
        },
        ["tapInteract"] = {
            ["name"] = { source = "Tap interacts, hold is a lean", key = "UI_LaoYu_ModOptionsText_VPInterface_tapInteract_Name" },
            ["tooltip"] = { source = "For an Interact key that is also a Viewpoint lean key (Q/E). The action fires when you release the key after a short tap; holding it longer (leaning) does nothing when you let go. Best with the Scroll interaction style. Hold-for-menu and hold-for-full-inventory are off while this is on.", key = "UI_LaoYu_ModOptionsText_VPInterface_tapInteract_Tooltip" },
        },
        ["tapMs"] = {
            ["name"] = { source = "Tap time (ms)", key = "UI_LaoYu_ModOptionsText_VPInterface_tapMs_Name" },
            ["tooltip"] = { source = "A press released within this many milliseconds counts as a tap; anything longer is a hold.", key = "UI_LaoYu_ModOptionsText_VPInterface_tapMs_Tooltip" },
        },
        ["uiScale"] = {
            ["name"] = { source = "Interface size", key = "UI_LaoYu_ModOptionsText_VPInterface_uiScale_Name" },
            ["tooltip"] = { source = "Multiplies the game's own font size setting.", key = "UI_LaoYu_ModOptionsText_VPInterface_uiScale_Tooltip" },
        },
        ["vanillaCrafting"] = {
            ["name"] = { source = "Use the game's crafting window", key = "UI_LaoYu_ModOptionsText_VPInterface_vanillaCrafting_Name" },
            ["tooltip"] = { source = "The crafting key opens the game's own crafting window (with the mouse cursor freed) instead of the Viewpoint crafting tab. A workaround if the crafting tab is slow on your machine.", key = "UI_LaoYu_ModOptionsText_VPInterface_vanillaCrafting_Tooltip" },
        },
        ["vanillaHealth"] = {
            ["name"] = { source = "Use the game's health window", key = "UI_LaoYu_ModOptionsText_VPInterface_vanillaHealth_Name" },
            ["tooltip"] = { source = "The health key and the hub's Health tab open the game's own health window (with the cursor freed) instead of the Viewpoint health tab. Turned on by itself while Wounds Overhaul is active, whose examine, stitch and treat mechanics live in that window.", key = "UI_LaoYu_ModOptionsText_VPInterface_vanillaHealth_Tooltip" },
        },
        ["vanillaInventory"] = {
            ["name"] = { source = "Use the game's inventory windows", key = "UI_LaoYu_ModOptionsText_VPInterface_vanillaInventory_Name" },
            ["tooltip"] = { source = "For inventory mods: in first or third person the inventory key opens the game's inventory and loot windows (and whatever another mod made of them) with the cursor freed, instead of the Viewpoint inventory. The Viewpoint inventory stays on the hub's side rail.", key = "UI_LaoYu_ModOptionsText_VPInterface_vanillaInventory_Tooltip" },
        },
        ["vitalsHud"] = {
            ["name"] = { source = "Stamina and health bars", key = "UI_LaoYu_ModOptionsText_VPInterface_vitalsHud_Name" },
            ["tooltip"] = { source = "Bottom left: a stamina bar while you are not fully rested and a health bar while you are hurt. Both fade out when full.", key = "UI_LaoYu_ModOptionsText_VPInterface_vitalsHud_Tooltip" },
        },
        ["weaponHud"] = {
            ["name"] = { source = "Firearm readout", key = "UI_LaoYu_ModOptionsText_VPInterface_weaponHud_Name" },
            ["tooltip"] = { source = "Rounds loaded, chamber, fire mode and jams of the firearm in hand.", key = "UI_LaoYu_ModOptionsText_VPInterface_weaponHud_Tooltip" },
        },
        ["windowBehind"] = {
            ["name"] = { source = "Windows behind sinks and counters", key = "UI_LaoYu_ModOptionsText_VPInterface_windowBehind_Name" },
            ["tooltip"] = { source = "When a sink, counter or shelf sits on a window's tile, the window's Open/Close, Climb through, Smash and Remove glass entries are listed too, not only the furniture's.", key = "UI_LaoYu_ModOptionsText_VPInterface_windowBehind_Tooltip" },
        },
        ["zoneLines"] = {
            ["name"] = { source = "Safehouse and safe zone borders", key = "UI_LaoYu_ModOptionsText_VPInterface_zoneLines_Name" },
            ["tooltip"] = { source = "On servers, a line on the ground at the edge of your safehouse (green) and non-PvP zones (blue) within 30 tiles; staff also see other safehouses (red). Replaces the isometric zone fill, which cannot be drawn in first or third person.", key = "UI_LaoYu_ModOptionsText_VPInterface_zoneLines_Tooltip" },
        },
    },
    ["ViewpointAdvancedThrowables"] = {
        ["attackThrows"] = {
            ["name"] = { source = "Attack button throws grenades and other throwables", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_attackThrows_Name" },
            ["tooltip"] = { source = "Uses the game's Attack binding while Viewpoint drives the view. Hold to charge, release to throw.", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_attackThrows_Tooltip" },
        },
        ["autoArc"] = {
            ["name"] = { source = "Aim assist: arc onto the point under the crosshair when in reach", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_autoArc_Name" },
        },
        ["autoEquipNext"] = {
            ["name"] = { source = "Equip the next one of the same item after a throw", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_autoEquipNext_Name" },
        },
        ["chargeIndicator"] = {
            ["name"] = { source = "Thin charge bar under the crosshair", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_chargeIndicator_Name" },
        },
        ["crouchRolls"] = {
            ["name"] = { source = "Crouching rolls the throw along the ground", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_crouchRolls_Name" },
        },
        ["debugDraw"] = {
            ["name"] = { source = "Debug trajectory drawing and logging", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_debugDraw_Name" },
            ["tooltip"] = { source = "Release point, camera ray, velocity, predicted and actual paths, collisions, ownership. On servers only when the admin allows it.", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_debugDraw_Tooltip" },
        },
        ["effectLights"] = {
            ["name"] = { source = "Explosions and fires light up their surroundings", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_effectLights_Name" },
        },
        ["effectQuality"] = {
            ["name"] = { source = "Effect detail", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_effectQuality_Name" },
            ["tooltip"] = { source = "How many particles each effect uses. Lower it if big fires or smoke clouds cost too much.", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_effectQuality_Tooltip" },
        },
        ["effects"] = {
            ["name"] = { source = "3D effects for explosions, smoke grenades and flashbangs", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_effects_Name" },
            ["tooltip"] = { source = "Fireballs, sparks, debris, smoke and dust drawn inside Viewpoint's first and third person view.", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_effects_Tooltip" },
        },
        ["fireEffects"] = {
            ["name"] = { source = "3D flames and smoke for every fire", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_fireEffects_Name" },
            ["tooltip"] = { source = "In Viewpoint the game's own fire and smoke sprites are not shown; this draws them in 3D.", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_fireEffects_Tooltip" },
        },
        ["keyCancel"] = {
            ["name"] = { source = "Cancel a prepared throw", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_keyCancel_Name" },
        },
        ["keyCook"] = {
            ["name"] = { source = "Start the fuse while holding (cookable items only)", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_keyCook_Name" },
        },
        ["keyRoll"] = {
            ["name"] = { source = "Roll along the ground (hold while releasing)", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_keyRoll_Name" },
        },
        ["keyThrow"] = {
            ["name"] = { source = "Throw held item (hold to charge)", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_keyThrow_Name" },
            ["tooltip"] = { source = "Throws any throwable object in your hand, including bottles, cans, rocks and tools.", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_keyThrow_Tooltip" },
        },
        ["keyUnderhand"] = {
            ["name"] = { source = "Underhand toss (hold while releasing)", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_keyUnderhand_Name" },
        },
        ["previewMode"] = {
            ["name"] = { source = "Trajectory preview while preparing", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_previewMode_Name" },
            ["tooltip"] = { source = "Simple shows where it will land; Full adds a faint arc. The server may limit this.", key = "UI_LaoYu_ModOptionsText_ViewpointAdvancedThrowables_previewMode_Tooltip" },
        },
    },
    ["ViewpointRollingHills"] = {
        ["enabled"] = {
            ["name"] = { source = "Enable rolling hills", key = "UI_LaoYu_ModOptionsText_ViewpointRollingHills_enabled_Name" },
            ["tooltip"] = { source = "Adds smooth visual elevation in the countryside. Rolling Hills mode keeps towns flat; combined mode uses Viewpoint's city relief. Rural buildings sit on level hill-height pads.", key = "UI_LaoYu_ModOptionsText_ViewpointRollingHills_enabled_Tooltip" },
        },
        ["height"] = {
            ["name"] = { source = "Terrain intensity", key = "UI_LaoYu_ModOptionsText_ViewpointRollingHills_height_Name" },
            ["tooltip"] = { source = "Adjusts overall terrain strength. This is not a maximum hill height. Changing this regenerates the terrain.", key = "UI_LaoYu_ModOptionsText_ViewpointRollingHills_height_Tooltip" },
        },
        ["terrainSource"] = {
            ["name"] = { source = "Terrain source", key = "UI_LaoYu_ModOptionsText_ViewpointRollingHills_terrainSource_Name" },
            ["tooltip"] = { source = "Choose Rolling Hills, Viewpoint, or Viewpoint cities with Rolling Hills countryside. Switching preserves both sets of terrain settings.", key = "UI_LaoYu_ModOptionsText_ViewpointRollingHills_terrainSource_Tooltip" },
        },
    },
    ["ViewpointSourceMovement"] = {
        ["debugHud"] = {
            ["name"] = { source = "Debug overlay", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_debugHud_Name" },
        },
        ["enabled"] = {
            ["name"] = { source = "Enabled", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_enabled_Name" },
            ["tooltip"] = { source = "Turn the entire mod on or off", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_enabled_Tooltip" },
        },
        ["fpOnly"] = {
            ["name"] = { source = "First-person only", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_fpOnly_Name" },
        },
        ["jumpAnim"] = {
            ["name"] = { source = "Jumping animation", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_jumpAnim_Name" },
        },
        ["jumpKey"] = {
            ["name"] = { source = "Source jump", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_jumpKey_Name" },
        },
        ["speedHud"] = {
            ["name"] = { source = "Speed overlay", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_speedHud_Name" },
        },
        ["toggleKey"] = {
            ["name"] = { source = "Source movement on/off", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_toggleKey_Name" },
            ["tooltip"] = { source = "Hotkey to turn it on or off in game", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_toggleKey_Tooltip" },
        },
        ["wheelJump"] = {
            ["name"] = { source = "Jump on mouse wheel", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_wheelJump_Name" },
        },
        ["wireHud"] = {
            ["name"] = { source = "Collision overlay", key = "UI_LaoYu_ModOptionsText_ViewpointSourceMovement_wireHud_Name" },
        },
    },
    ["ViewpointTileFix"] = {
        ["completeRoofs"] = {
            ["name"] = { source = "Complete the roofs", key = "UI_LaoYu_ModOptionsText_ViewpointTileFix_completeRoofs_Name" },
            ["tooltip"] = { source = "Adds the missing back halves of roofs, roof corners and gable walls (drawn by Viewpoint), and gives gable ends the material of the wall under them. Off: puts everything back around you and wherever you go.", key = "UI_LaoYu_ModOptionsText_ViewpointTileFix_completeRoofs_Tooltip" },
        },
        ["inspect"] = {
            ["name"] = { source = "Save the tiles around me", key = "UI_LaoYu_ModOptionsText_ViewpointTileFix_inspect_Name" },
            ["tooltip"] = { source = "Writes every tile around you, up to the roofs, to Zomboid/Lua/ViewpointTileFix_dump.txt.", key = "UI_LaoYu_ModOptionsText_ViewpointTileFix_inspect_Tooltip" },
        },
    },
    ["ViewpointTrueLighting"] = {
        ["colourTemperatures"] = {
            ["name"] = { source = "Flashlight colour temperatures", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_colourTemperatures_Name" },
            ["tooltip"] = { source = "Each flashlight has its own colour: cheap bulbs warm, better krypton or xenon bulbs whiter.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_colourTemperatures_Tooltip" },
        },
        ["debug"] = {
            ["name"] = { source = "Debug overlay", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_debug_Name" },
            ["tooltip"] = { source = "Exposure, light meter, environment, flashlight carrying and motion, flicker and feature status in the top-right corner, plus verbose console logging.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_debug_Tooltip" },
        },
        ["enabled"] = {
            ["name"] = { source = "Enable the living light", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_enabled_Name" },
            ["tooltip"] = { source = "Off: the flashlight exactly where Viewpoint aims it, steady fires.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_enabled_Tooltip" },
        },
        ["fireFlicker"] = {
            ["name"] = { source = "Fires and flames flicker", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_fireFlicker_Name" },
            ["tooltip"] = { source = "Campfires, fireplaces, barbecues, burning buildings, candles and lanterns breathe softly instead of shining steadily.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_fireFlicker_Tooltip" },
        },
        ["flashMotion"] = {
            ["name"] = { source = "Flashlight motion", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_flashMotion_Name" },
            ["tooltip"] = { source = "The beam has weight: it trails a quick turn by a degree or two and catches up, moves with your steps, drifts with your breathing, kicks when you fire. Much steadier while aiming down sights.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_flashMotion_Tooltip" },
        },
        ["headlamps"] = {
            ["name"] = { source = "Head-mounted lights follow your view", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_headlamps_Name" },
            ["tooltip"] = { source = "Lights worn or attached on the head point where you look, free-look included, instead of from the hand.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_headlamps_Tooltip" },
        },
        ["headlightBrightness"] = {
            ["name"] = { source = "Headlight brightness", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_headlightBrightness_Name" },
            ["tooltip"] = { source = "How bright car head lamps are on the road, times Viewpoint's own (a sealed halogen low beam). 4 lights the road well ahead; raise it if the road still looks dark at night.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_headlightBrightness_Tooltip" },
        },
        ["headlightReach"] = {
            ["name"] = { source = "Headlight reach", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_headlightReach_Name" },
            ["tooltip"] = { source = "How far the beams reach, times Viewpoint's own (36 squares for a new lamp).", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_headlightReach_Tooltip" },
        },
        ["lampDebug"] = {
            ["name"] = { source = "Log lamp changes", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_lampDebug_Name" },
            ["tooltip"] = { source = "Writes to the console once a second how often the set of lamps Viewpoint draws changed (for reporting blinking lamps).", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_lampDebug_Tooltip" },
        },
        ["lampsFollowView"] = {
            ["name"] = { source = "Street lamps ahead come first", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_lampsFollowView_Name" },
            ["tooltip"] = { source = "Viewpoint draws 48 lights at a time. On: the lamps down the street you are looking at are drawn, far out, and kept for a few seconds after you look away, so they stay lit while you look around. Off: the nearest lights in every direction, whichever way you face (try this if lamps still blink in a very dense town).", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_lampsFollowView_Tooltip" },
        },
        ["stormSag"] = {
            ["name"] = { source = "Lights dip when lightning strikes close", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_stormSag_Name" },
            ["tooltip"] = { source = "When lightning strikes nearby, street lamps and room lights sag and stutter for a moment, as the power does in a storm, then come back.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_stormSag_Tooltip" },
        },
        ["weaponAlign"] = {
            ["name"] = { source = "Weapon lights follow the sights", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_weaponAlign_Name" },
            ["tooltip"] = { source = "A light on a gun lines up with the sights as you aim down them (Project Viewpoint: Recoil & ADS).", key = "UI_LaoYu_ModOptionsText_ViewpointTrueLighting_weaponAlign_Tooltip" },
        },
    },
    ["ViewpointTrueWeathers"] = {
        ["autoWipers"] = {
            ["name"] = { source = "Automatic wipers", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_autoWipers_Name" },
            ["tooltip"] = { source = "Wipers start by themselves when it rains or snows and the engine runs. The wiper key overrides them.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_autoWipers_Tooltip" },
        },
        ["blizzard"] = {
            ["name"] = { source = "Severe blizzards", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_blizzard_Name" },
            ["tooltip"] = { source = "The game's strongest blizzards become white-outs: close to twice the snow, the world closes in to a few dozen metres, snow streams along the ground under a low grey lid.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_blizzard_Tooltip" },
        },
        ["bolts"] = {
            ["name"] = { source = "Visible lightning bolts", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_bolts_Name" },
            ["tooltip"] = { source = "Near and medium strikes show the bolt itself, behind anything closer to you.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_bolts_Tooltip" },
        },
        ["breath"] = {
            ["name"] = { source = "Breath in cold air", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_breath_Name" },
            ["tooltip"] = { source = "Your breath shows below about 4 C, faster when you run.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_breath_Tooltip" },
        },
        ["carSnow"] = {
            ["name"] = { source = "Snow on cars", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_carSnow_Name" },
            ["tooltip"] = { source = "Cars standing in the open slowly gather their own layer of snow. Driving blows it off and a running engine or warm air melts it.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_carSnow_Tooltip" },
        },
        ["cloudFlashes"] = {
            ["name"] = { source = "Flashes inside distant storm clouds", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_cloudFlashes_Name" },
            ["tooltip"] = { source = "Between the game's strikes, far-off clouds flicker and rumble. Only on your screen; nothing in the game changes.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_cloudFlashes_Tooltip" },
        },
        ["contactShadows"] = {
            ["name"] = { source = "Contact shadows", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_contactShadows_Name" },
            ["tooltip"] = { source = "A short ray towards the sun from every lit point grounds feet, tyres and small objects so nothing floats above its shadow, and gives characters shadow detail further away than the shadow maps reach. Costs a little frame rate.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_contactShadows_Tooltip" },
        },
        ["controlKey"] = {
            ["name"] = { source = "Open weather control", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_controlKey_Name" },
            ["tooltip"] = { source = "Opens the weather control panel for testing: presets from drizzle to blizzard, manual climate, lightning strikes and time of day. Single player, or on a server with climate admin rights (also in the admin panel as Weather control).", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_controlKey_Tooltip" },
        },
        ["debris"] = {
            ["name"] = { source = "Wind-blown leaves and litter", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_debris_Name" },
            ["tooltip"] = { source = "Strong wind carries leaves (autumn colours in autumn) and scraps of paper past you.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_debris_Tooltip" },
        },
        ["debug"] = {
            ["name"] = { source = "Debug overlay", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_debug_Name" },
            ["tooltip"] = { source = "Weather state, climate values, lightning events, shader API and feature status in the top-left corner, plus verbose console logging.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_debug_Tooltip" },
        },
        ["drips"] = {
            ["name"] = { source = "Rain dripping off roofs and porches", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_drips_Name" },
            ["tooltip"] = { source = "Water runs off the edges of roofs, porches and awnings while it rains and for a few minutes after.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_drips_Tooltip" },
        },
        ["enabled"] = {
            ["name"] = { source = "Enable True Weathers", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_enabled_Name" },
            ["tooltip"] = { source = "Off returns everything to Viewpoint's own weather at once.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_enabled_Tooltip" },
        },
        ["farWeather"] = {
            ["name"] = { source = "Rain and snow out to the horizon", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_farWeather_Name" },
            ["tooltip"] = { source = "Falling rain, snow and hail, and snow blowing along the ground, drawn across everything you can see instead of only around you. Cheap: one screen pass.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_farWeather_Tooltip" },
        },
        ["fogBanks"] = {
            ["name"] = { source = "Low fog banks", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_fogBanks_Name" },
            ["tooltip"] = { source = "Patchy ground fog on calm, humid mornings, after rain and in spring and autumn. Burns off by mid-morning.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_fogBanks_Tooltip" },
        },
        ["footprints"] = {
            ["name"] = { source = "Footprints in the snow", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_footprints_Name" },
            ["tooltip"] = { source = "You, other players and zombies leave footprints in snow on the ground, which fresh snow slowly fills in. On a server everyone sees the same prints, including ones made before they arrived.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_footprints_Tooltip" },
        },
        ["footsteps"] = {
            ["name"] = { source = "Splashes under your feet", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_footsteps_Name" },
            ["tooltip"] = { source = "Walking on wet ground outdoors kicks up small splashes.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_footsteps_Tooltip" },
        },
        ["groundMap"] = {
            ["name"] = { source = "Weather on the ground where it fell", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_groundMap_Name" },
            ["tooltip"] = { source = "Snow, puddles and wet ground build up and melt where the weather actually fell, kilometres around you: with regional weather a storm that passed to the north leaves the north white and the south bare, and you see the edge from afar. On a server everyone sees the same ground. Untick to draw everything you see with the state where you stand.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_groundMap_Tooltip" },
        },
        ["hail"] = {
            ["name"] = { source = "Hail in severe storms", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_hail_Name" },
            ["tooltip"] = { source = "Some severe thunderstorms bring bursts of hail, bouncing off the ground (not in winter's cold).", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_hail_Tooltip" },
        },
        ["haze"] = {
            ["name"] = { source = "Rain haze and mist", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_haze_Name" },
            ["tooltip"] = { source = "Heavy rain and storms swallow the distance; calm, humid mornings and evenings after rain keep a low mist.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_haze_Tooltip" },
        },
        ["leafShadows"] = {
            ["name"] = { source = "Dappled tree shadows", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_leafShadows_Name" },
            ["tooltip"] = { source = "Tree shadows let the sun through gaps in the leaves, swaying with the wind, with more light coming through as the leaves thin out in autumn and winter.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_leafShadows_Tooltip" },
        },
        ["lightning"] = {
            ["name"] = { source = "Lightning lights the world", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_lightning_Name" },
            ["tooltip"] = { source = "Near strikes briefly light streets, rain and haze; distant ones only the clouds. Follows the game's \"disable lightning\" option.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_lightning_Tooltip" },
        },
        ["lightningBrightness"] = {
            ["name"] = { source = "Lightning brightness", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_lightningBrightness_Name" },
        },
        ["lightningShadows"] = {
            ["name"] = { source = "Lightning casts shadows", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_lightningShadows_Name" },
            ["tooltip"] = { source = "A near strike lights the world from where it hit: hard shadows outside and light pouring in through the windows.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_lightningShadows_Tooltip" },
        },
        ["nightSky"] = {
            ["name"] = { source = "Night sky", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_nightSky_Name" },
            ["tooltip"] = { source = "While the power is on, the towns and Louisville glow orange on the horizon and wash out the faint stars. After the power fails the glow dies away over a few nights and the Milky Way comes out sharply, with airglow and the zodiacal light. The planets stand where they really were in 1993, the real lunar eclipses of 1993 and 1994 turn the moon copper red, and on rare nights an aurora lights the northern horizon.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_nightSky_Tooltip" },
        },
        ["packFollows"] = {
            ["name"] = { source = "Shader pack keeps your render scale", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_packFollows_Name" },
            ["tooltip"] = { source = "Viewpoint keeps the quality preset, the render scale, the upscaler (FSR, XeSS, DLSS) and the anti-aliasing separately for every shader pack, and sets them to suit your graphics card only for its own packs. On: the True Weathers pack takes those from the pack you came from (the Default pack the first time), so it runs as fast as that pack. Change them for the True Weathers pack in Viewpoint's settings and they stay yours.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_packFollows_Tooltip" },
        },
        ["playerSnow"] = {
            ["name"] = { source = "Snow on players", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_playerSnow_Name" },
            ["tooltip"] = { source = "Standing out in falling snow, your clothes and gear (and other players') slowly turn white. Going indoors, warming up or rain melts it off. It never lands on zombies.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_playerSnow_Tooltip" },
        },
        ["precipitation"] = {
            ["name"] = { source = "Storm intensity", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_precipitation_Name" },
            ["tooltip"] = { source = "Drizzle stays fine and sparse, downpours fill in with longer streaks, storms sweep curtains of rain through and gust harder.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_precipitation_Tooltip" },
        },
        ["profiles"] = {
            ["name"] = { source = "Seasonal weather profiles", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_profiles_Name" },
            ["tooltip"] = { source = "Named looks for each season and weather: Kentucky summer haze, grey autumn overcast, crisp winter days, green-tinged thunderstorms, white-outs, blue rainy nights. Add your own in Zomboid/TrueWeathers/profiles.txt.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_profiles_Tooltip" },
        },
        ["quality"] = {
            ["name"] = { source = "Quality", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_quality_Name" },
            ["tooltip"] = { source = "How many world-detail particles (drips, rings, leaves, hail) there can be, how many layers of distant rain and snow are drawn, and how often storm clouds flash.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_quality_Tooltip" },
        },
        ["rainbows"] = {
            ["name"] = { source = "Rainbows", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_rainbows_Name" },
            ["tooltip"] = { source = "When the sun breaks through low behind you during or right after a shower.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_rainbows_Tooltip" },
        },
        ["rings"] = {
            ["name"] = { source = "Rain rings on puddles and water", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_rings_Name" },
            ["tooltip"] = { source = "Rings spread where drops hit wet ground, puddles, rivers and lakes.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_rings_Tooltip" },
        },
        ["seasonal"] = {
            ["name"] = { source = "Seasonal air and light after storms", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_seasonal_Name" },
            ["tooltip"] = { source = "Hazy humid summer afternoons, crisp cold winter days, and light shafts when the sun breaks through after a storm.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_seasonal_Tooltip" },
        },
        ["skyEvents"] = {
            ["name"] = { source = "Shooting stars and fireballs", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_skyEvents_Name" },
            ["tooltip"] = { source = "Shooting stars on any dark night and many more during the real meteor showers (Perseids in August, Geminids in December and the rest), long slow earthgrazers, and rare fireballs that light up the ground, break apart and leave a glowing smoke trail; the biggest are followed minutes later by a sonic boom.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_skyEvents_Tooltip" },
        },
        ["skyOptics"] = {
            ["name"] = { source = "Halos, light pillars and moonbows", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_skyOptics_Name" },
            ["tooltip"] = { source = "A ring round the sun or moon and sun dogs either side of a low sun in the thin high cloud that comes before rain. Light pillars over lamps on freezing, still nights. Moonbows by moonlight after a shower and white fogbows in thin fog.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_skyOptics_Tooltip" },
        },
        ["skyTraffic"] = {
            ["name"] = { source = "Satellites and aircraft", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_skyTraffic_Name" },
            ["tooltip"] = { source = "Satellites cross the sky after dusk and before dawn and fade as they enter the earth's shadow; Mir and now and then the Space Shuttle. Contrails by day and blinking aircraft lights by night, thinning out over the first weeks until they stop. Later on, dead satellites come down as slow trains of glowing pieces.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_skyTraffic_Tooltip" },
        },
        ["snowCover"] = {
            ["name"] = { source = "Snow builds up", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_snowCover_Name" },
            ["tooltip"] = { source = "Snow settles on open ground and roofs out to the horizon while it snows: a light flurry leaves a dusting, a long storm buries the ground deep. It melts in warm air, sunshine and rain, slowly at first while the ground is still cold.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_snowCover_Tooltip" },
        },
        ["snowDrifts"] = {
            ["name"] = { source = "Snow drifts and doorways", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_snowDrifts_Name" },
            ["tooltip"] = { source = "Snow banks up against walls and fences, more on the side away from the wind, and blows a little way in through open doors and under porches. It stops at the edge of buildings.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_snowDrifts_Tooltip" },
        },
        ["softShadows"] = {
            ["name"] = { source = "Shadows that follow the weather", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_softShadows_Name" },
            ["tooltip"] = { source = "Sun and moon shadows are sharp where they touch and softer further from what casts them. A clear day stays crisp, golden hour is softer, and haze, rain and an overcast sky spread the edges wide. Heavy cloud washes shadows out, moon shadows weaken as the moon wanes, and in fog and heavy rain distant shadows fade into the air.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_softShadows_Tooltip" },
        },
        ["steam"] = {
            ["name"] = { source = "Steam after rain", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_steam_Name" },
            ["tooltip"] = { source = "When the sun comes out on warm wet ground after rain, thin steam rises off it.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_steam_Tooltip" },
        },
        ["stormLights"] = {
            ["name"] = { source = "Sprites, heat lightning and St. Elmo's fire", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_stormLights_Name" },
            ["tooltip"] = { source = "Red sprites flash high over distant storms at night, distant storms flicker silently on warm evenings, and St. Elmo's fire glows blue on your head, a raised barrel and the fence posts around you when lightning is about to strike close.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_stormLights_Tooltip" },
        },
        ["stormSky"] = {
            ["name"] = { source = "Storms you can see coming", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_stormSky_Name" },
            ["tooltip"] = { source = "Thunder cells tower on the horizon with rain shafts under them, and an approaching storm's front builds up where the weather comes from before it reaches you.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_stormSky_Tooltip" },
        },
        ["thunderVolume"] = {
            ["name"] = { source = "Rolling thunder volume", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_thunderVolume_Name" },
            ["tooltip"] = { source = "Extra rumbles and long rolls after each clap. The game's own thunder keeps the game's volume.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_thunderVolume_Tooltip" },
        },
        ["tracks"] = {
            ["name"] = { source = "Tyre tracks and body imprints", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_tracks_Name" },
            ["tooltip"] = { source = "Cars leave tyre tracks in the snow and bodies leave an imprint where they fall. Fresh snow slowly fills them in. In the wet, fresh tracks squeeze the water out and dark wet prints follow people onto drying ground; where a car stood or a body lay stays dry until the rain wets it over.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_tracks_Tooltip" },
        },
        ["usePack"] = {
            ["name"] = { source = "Use the True Weathers shader pack", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_usePack_Name" },
            ["tooltip"] = { source = "When you load into a game (single player or a server), Viewpoint is set to draw with the True Weathers & Lighting shader pack, which draws the realistic lights, the storm sky, the rain glow and the weather colour grade. Untick to keep another pack you picked in Viewpoint's settings. A server that locks shader packs still decides.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_usePack_Tooltip" },
        },
        ["water"] = {
            ["name"] = { source = "Standing water", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_water_Name" },
            ["tooltip"] = { source = "Rain beyond what the ground soaks up stands in puddles that grow and join in a long downpour (a drizzle only wets the ground), pools along the foot of walls and kerbs and blows in a little way at open doors. It soaks away and dries with sun, warmth and wind, slowly in damp air, so puddles last for hours after heavy rain. A thaw adds its melt water.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_water_Tooltip" },
        },
        ["weatherHalfRes"] = {
            ["name"] = { source = "Faster distant weather (half resolution)", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_weatherHalfRes_Name" },
            ["tooltip"] = { source = "Rain, snow, fog banks and lamp glow out to the horizon are drawn at half resolution and scaled up: much higher frame rates in storms, a little softer. Untick for the sharpest distant rain and snow.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_weatherHalfRes_Tooltip" },
        },
        ["weatherLights"] = {
            ["name"] = { source = "Lights glow in fog, rain and snow", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_weatherLights_Name" },
            ["tooltip"] = { source = "Street lamps, fires and windows glow in the fog, rain and snow around them, and flashlight beams stand out as shafts in the air (yours and other players'). Strongest in a fog storm and a white-out.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_weatherLights_Tooltip" },
        },
        ["wetCars"] = {
            ["name"] = { source = "Wet cars", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_wetCars_Name" },
            ["tooltip"] = { source = "Cars standing in the rain darken and gather rain beads, which dry off in the sun and wind and with a warm engine.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_wetCars_Tooltip" },
        },
        ["wetPlayers"] = {
            ["name"] = { source = "Wet players", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_wetPlayers_Name" },
            ["tooltip"] = { source = "Out in the rain your clothes and gear (and other players') darken as they soak through and drip once soaked; indoors and in the warm they slowly dry. Never on zombies.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_wetPlayers_Tooltip" },
        },
        ["wetSurfaces"] = {
            ["name"] = { source = "Wet surfaces", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_wetSurfaces_Name" },
            ["tooltip"] = { source = "Roads and roofs darken and shine soon after rain starts and dry with sun, wind and warmth afterwards (never drier than the game says).", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_wetSurfaces_Tooltip" },
        },
        ["wind"] = {
            ["name"] = { source = "Wind inertia and gusts", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_wind_Name" },
            ["tooltip"] = { source = "Falling rain and snow follow the wind with weight: gusts lean it over and swing its direction, never snapping.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_wind_Tooltip" },
        },
        ["windows"] = {
            ["name"] = { source = "Rain and frost on windows", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_windows_Name" },
            ["tooltip"] = { source = "From inside, rain beads and runs down the window glass and frost grows on it in hard cold.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_windows_Tooltip" },
        },
        ["windshield"] = {
            ["name"] = { source = "Rain, snow and frost on vehicle glass", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_windshield_Name" },
            ["tooltip"] = { source = "Rain beads and runs on every car's windows, blown back at speed; snow settles, parked cars frost over in hard cold, and the glass mists up when you get in from the cold. Wipers clear the windshield of running cars.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_windshield_Tooltip" },
        },
        ["wiperKey"] = {
            ["name"] = { source = "Wiper key", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_wiperKey_Name" },
            ["tooltip"] = { source = "In a vehicle: automatic, off, slow, fast.", key = "UI_LaoYu_ModOptionsText_ViewpointTrueWeathers_wiperKey_Tooltip" },
        },
    },
}

local ROW_TEXT_KEYS = {
    ["ImmersiveDrivingCamera"] = {
        ["title"] = {
            ["Acceleration and braking"] = "UI_LaoYu_Driving_Group_1",
            ["Body movement"] = "UI_LaoYu_Driving_Group_11",
            ["Cornering"] = "UI_LaoYu_Driving_Group_3",
            ["Head look"] = "UI_LaoYu_Driving_Group_6",
            ["Head motion"] = "UI_LaoYu_Driving_Group_4",
            ["Ignition"] = "UI_LaoYu_Driving_Group_9",
            ["Impacts"] = "UI_LaoYu_Driving_Group_2",
            ["Passengers"] = "UI_LaoYu_Driving_Group_8",
            ["Road vibration"] = "UI_LaoYu_Driving_Group_5",
            ["Steering hands"] = "UI_LaoYu_Driving_Group_7",
            ["Subtle body movement"] = "UI_LaoYu_Driving_Group_10",
        },
    },
    ["ProjectViewpointADS"] = {
        ["description"] = {
            ["Without picture-in-picture, magnified scopes magnify the whole first-person view behind a lens mask."] = "UI_LaoYu_ADS_Description_7",
        },
        ["title"] = {
            ["Aim down sights"] = "UI_LaoYu_ADS_Title_1",
            ["Developer"] = "UI_LaoYu_ADS_Title_6",
            ["Optics"] = "UI_LaoYu_ADS_Title_4",
            ["Physical weapon presence"] = "UI_LaoYu_ADS_Title_3",
            ["Scope zoom and zeroing"] = "UI_LaoYu_ADS_Title_5",
            ["Weapon handling feel (visual)"] = "UI_LaoYu_ADS_Title_2",
        },
    },
    ["ProjectViewpointParkour"] = {
        ["title"] = {
            ["Keys (the moves, falls, slips, roofs, FPS mode and the Parkour skill are in the Sandbox options)"] = "UI_LaoYu_Parkour_Group_1",
        },
    },
    ["ProjectViewpointQOL"] = {
        ["description"] = {
            ["Viewpoint Hands detected: loot, container, cursor, first-aid and wheel-camera features are handled by Viewpoint Hands. Camera extras, auto-walk and speed control remain here."] = "UI_LaoYu_QOL_Description_1",
        },
        ["title"] = {
            ["Additional Features"] = "UI_LaoYu_QOL_Title_15",
            ["Appliance, Device & Interaction Windows"] = "UI_LaoYu_QOL_Title_3",
            ["Camera"] = "UI_LaoYu_QOL_Title_13",
            ["Container Ammunition & Magazine Loading"] = "UI_LaoYu_QOL_Title_11",
            ["Container Crafting"] = "UI_LaoYu_QOL_Title_10",
            ["Container Food, Drinks & Consumables"] = "UI_LaoYu_QOL_Title_7",
            ["Container Literature & Books"] = "UI_LaoYu_QOL_Title_8",
            ["Container Loot & Equip"] = "UI_LaoYu_QOL_Title_6",
            ["FOV Camera Zoom (1st & 3rd Person)"] = "UI_LaoYu_QOL_Title_4",
            ["First-Aid & Medical Supplies"] = "UI_LaoYu_QOL_Title_9",
            ["General"] = "UI_LaoYu_QOL_Title_16",
            ["Hands-Free Auto-Walk & Mouse Steering"] = "UI_LaoYu_QOL_Title_12",
            ["Hotbar Cycling (Modifier + Mouse Wheel)"] = "UI_LaoYu_QOL_Title_5",
            ["Inventory Mouse Control"] = "UI_LaoYu_QOL_Title_1",
            ["Mouse Control"] = "UI_LaoYu_QOL_Title_17",
            ["Radial & Wheel Menus"] = "UI_LaoYu_QOL_Title_2",
        },
    },
    ["VPInterface"] = {
        ["title"] = {
            ["Aim prompt extras"] = "UI_LaoYu_Interface_Title_3",
            ["Development"] = "UI_LaoYu_Interface_Title_7",
            ["Display"] = "UI_LaoYu_Interface_Title_2",
            ["HUD layout"] = "UI_LaoYu_Interface_Title_4",
            ["Interaction"] = "UI_LaoYu_Interface_Title_1",
            ["Inventory extras"] = "UI_LaoYu_Interface_Title_5",
            ["Other mods"] = "UI_LaoYu_Interface_Title_6",
        },
    },
    ["ViewpointAdvancedThrowables"] = {
        ["title"] = {
            ["Aiming"] = "UI_LaoYu_VAT_Group_Aiming",
            ["Developer"] = "UI_LaoYu_VAT_Group_Developer",
            ["Effects"] = "UI_LaoYu_VAT_Group_Effects",
            ["Throwing"] = "UI_LaoYu_VAT_Group_Throwing",
        },
    },
    ["ViewpointRollingHills"] = {
        ["description"] = {
            ["Also in Viewpoint settings: World > Rolling Hills > Terrain source. Combined terrain uses Viewpoint's city relief with gradual edges, and Rolling Hills outside cities. Small rural housing groups still follow Rolling Hills."] = "UI_LaoYu_RollingHills_Description_1",
            ["Existing rural fields keep their current hills. Remote wilderness has more rolling terrain with occasional taller, steeper hills."] = "UI_LaoYu_RollingHills_Description_4",
            ["Rendered terrain and camera elevation. Rolling Hills Physics is a separate optional addon for slope forces and jumps."] = "UI_LaoYu_RollingHills_Description_2",
            ["Roads follow the hills with limited sideways banking. Major highways remain gentle; occasional rural paved climbs can reach 25 degrees, dirt 29 degrees (20 in the Appalachians)."] = "UI_LaoYu_RollingHills_Description_5",
            ["Selected smaller waterways have wooded bluffs and valleys; water remains flat."] = "UI_LaoYu_RollingHills_Description_6",
            ["Supports Viewpoint's Vanilla, Default, Vivid and True Weathers & Lighting packs, plus the Minecraft shader bridge. Bliss and Photon are tested."] = "UI_LaoYu_RollingHills_Description_3",
        },
        ["title"] = {
            ["Rolling hills and wild countryside"] = "UI_LaoYu_RollingHills_Group_1",
        },
    },
    ["ViewpointSourceMovement"] = {
        ["title"] = {
            ["General"] = "UI_LaoYu_SourceMovement_Group_1",
            ["Jumping"] = "UI_LaoYu_SourceMovement_Group_2",
        },
    },
    ["ViewpointTrueLighting"] = {
        ["description"] = {
            ["Lighting for Viewpoint's first and third person, drawn by the \"True Weathers & Lighting\" shader pack (Delete > Graphics > Shaders). These settings are what happens around it: your eyes adapting, how your flashlight moves, fires flickering. Everything here is on your screen only."] = "UI_LaoYu_Lighting_Description_1",
        },
        ["title"] = {
            ["Car headlights"] = "UI_LaoYu_Lighting_Group_3",
            ["Developer"] = "UI_LaoYu_Lighting_Group_4",
            ["Flashlights"] = "UI_LaoYu_Lighting_Group_1",
            ["World lights"] = "UI_LaoYu_Lighting_Group_2",
        },
    },
    ["ViewpointTrueWeathers"] = {
        ["description"] = {
            ["Weather presentation for Viewpoint's first and third person. The game's climate decides the weather; this only changes how it looks and sounds, on your screen. Rain density and puddles themselves are in Viewpoint's own settings (Delete key)."] = "UI_LaoYu_Weather_Description_1",
        },
        ["title"] = {
            ["Atmosphere"] = "UI_LaoYu_Weather_Group_5",
            ["Developer"] = "UI_LaoYu_Weather_Group_9",
            ["Rain and snow"] = "UI_LaoYu_Weather_Group_1",
            ["Shadows"] = "UI_LaoYu_Weather_Group_3",
            ["Sky and seasons"] = "UI_LaoYu_Weather_Group_4",
            ["The sky"] = "UI_LaoYu_Weather_Group_2",
            ["Thunderstorms"] = "UI_LaoYu_Weather_Group_6",
            ["Vehicles"] = "UI_LaoYu_Weather_Group_8",
            ["World details"] = "UI_LaoYu_Weather_Group_7",
        },
    },
}

local COMBO_VALUE_KEYS = {
    ["FishingView"] = {
        ["biteSpeed"] = {
            ["Keep fast-forward"] = "UI_LaoYu_Fishing_Combo_biteSpeed_3",
            ["Normal speed"] = "UI_LaoYu_Fishing_Combo_biteSpeed_2",
            ["Pause"] = "UI_LaoYu_Fishing_Combo_biteSpeed_1",
        },
    },
    ["ProjectViewpointADS"] = {
        ["adsControl"] = {
            ["Aim (right mouse) raises the sights"] = "UI_LaoYu_ADS_Combo_adsControl_1",
            ["DayZ: click right mouse = sights, hold = hip fire"] = "UI_LaoYu_ADS_Combo_adsControl_4",
            ["Hip fire; ADS key toggles sights (remembered)"] = "UI_LaoYu_ADS_Combo_adsControl_3",
            ["Hold the ADS key while aiming"] = "UI_LaoYu_ADS_Combo_adsControl_2",
        },
        ["color"] = {
            ["Amber"] = "UI_LaoYu_ADS_Combo_color_3",
            ["Black"] = "UI_LaoYu_ADS_Combo_color_4",
            ["Green"] = "UI_LaoYu_ADS_Combo_color_2",
            ["Red"] = "UI_LaoYu_ADS_Combo_color_1",
        },
        ["pipQuality"] = {
            ["High"] = "UI_LaoYu_ADS_Combo_pipQuality_1",
            ["Low"] = "UI_LaoYu_ADS_Combo_pipQuality_3",
            ["Mid (default)"] = "UI_LaoYu_ADS_Combo_pipQuality_2",
        },
    },
    ["VPInterface"] = {
        ["interactStyle"] = {
            ["Hold for the menu"] = "UI_LaoYu_Interface_Combo_interactStyle_1",
            ["Scroll (no hold)"] = "UI_LaoYu_Interface_Combo_interactStyle_2",
            ["Vanilla"] = "UI_LaoYu_Interface_Combo_interactStyle_3",
        },
        ["itemTileSize"] = {
            ["Large"] = "UI_LaoYu_Interface_Combo_itemTileSize_3",
            ["Medium"] = "UI_LaoYu_Interface_Combo_itemTileSize_2",
            ["Small"] = "UI_LaoYu_Interface_Combo_itemTileSize_1",
        },
        ["logLevel"] = {
            ["Debug"] = "UI_LaoYu_Interface_Combo_logLevel_4",
            ["Errors"] = "UI_LaoYu_Interface_Combo_logLevel_1",
            ["Info"] = "UI_LaoYu_Interface_Combo_logLevel_3",
            ["Trace"] = "UI_LaoYu_Interface_Combo_logLevel_5",
            ["Warnings"] = "UI_LaoYu_Interface_Combo_logLevel_2",
        },
    },
    ["ViewpointAdvancedThrowables"] = {
        ["effectQuality"] = {
            ["High"] = "UI_LaoYu_VAT_Combo_effectQuality_High",
            ["Low"] = "UI_LaoYu_VAT_Combo_effectQuality_Low",
            ["Normal"] = "UI_LaoYu_VAT_Combo_effectQuality_Normal",
        },
        ["previewMode"] = {
            ["Full"] = "UI_LaoYu_VAT_Combo_previewMode_Full",
            ["Off"] = "UI_LaoYu_VAT_Combo_previewMode_Off",
            ["Simple"] = "UI_LaoYu_VAT_Combo_previewMode_Simple",
        },
    },
    ["ViewpointRollingHills"] = {
        ["height"] = {
            ["Balanced"] = "UI_LaoYu_RollingHills_Combo_height_2",
            ["Mild"] = "UI_LaoYu_RollingHills_Combo_height_1",
            ["More dramatic"] = "UI_LaoYu_RollingHills_Combo_height_3",
        },
        ["terrainSource"] = {
            ["Rolling Hills"] = "UI_LaoYu_RollingHills_Combo_terrainSource_1",
            ["Viewpoint cities + Rolling Hills countryside"] = "UI_LaoYu_RollingHills_Combo_terrainSource_3",
            ["Viewpoint terrain"] = "UI_LaoYu_RollingHills_Combo_terrainSource_2",
        },
    },
    ["ViewpointTrueLighting"] = {
        ["flashMotion"] = {
            ["Natural"] = "UI_LaoYu_Lighting_Combo_flashMotion_3",
            ["Off"] = "UI_LaoYu_Lighting_Combo_flashMotion_1",
            ["Subtle"] = "UI_LaoYu_Lighting_Combo_flashMotion_2",
        },
    },
    ["ViewpointTrueWeathers"] = {
        ["haze"] = {
            ["Dense"] = "UI_LaoYu_Weather_Combo_haze_4",
            ["Off"] = "UI_LaoYu_Weather_Combo_haze_1",
            ["Realistic"] = "UI_LaoYu_Weather_Combo_haze_3",
            ["Subtle"] = "UI_LaoYu_Weather_Combo_haze_2",
        },
        ["precipitation"] = {
            ["Full"] = "UI_LaoYu_Weather_Combo_precipitation_3",
            ["Off (Viewpoint's own)"] = "UI_LaoYu_Weather_Combo_precipitation_1",
            ["Subtle"] = "UI_LaoYu_Weather_Combo_precipitation_2",
        },
        ["quality"] = {
            ["High"] = "UI_LaoYu_Weather_Combo_quality_3",
            ["Low"] = "UI_LaoYu_Weather_Combo_quality_1",
            ["Medium"] = "UI_LaoYu_Weather_Combo_quality_2",
            ["Ultra"] = "UI_LaoYu_Weather_Combo_quality_4",
        },
    },
}

local PATCH_KEY = "LaoYuJavaModOptionsPatchV1"
local existingPatch = rawget(_G, PATCH_KEY)
if existingPatch and type(existingPatch.refresh) == "function" then
    existingPatch.refresh()
    return
end

local Patch = { mainOptionsHooked = false }
_G[PATCH_KEY] = Patch
local ORIGINAL_NAMES = setmetatable({}, { __mode = "k" })
local ORIGINAL_OPTION_FIELDS = setmetatable({}, { __mode = "k" })
local ORIGINAL_ROW_TEXTS = setmetatable({}, { __mode = "k" })
local ORIGINAL_COMBO_VALUES = setmetatable({}, { __mode = "k" })

local function languageName()
    if not Translator or not Translator.getLanguage then return "" end
    local okLanguage, language = pcall(function() return Translator.getLanguage() end)
    if not okLanguage or not language then return "" end
    local okName, name = pcall(function() return language:name() end)
    return okName and tostring(name) or ""
end

local function resolveTitle(modOptionsID, sourceName)
    if languageName() ~= "CN" then return nil end
    local id = modOptionsID ~= nil and tostring(modOptionsID) or nil
    local name = sourceName ~= nil and tostring(sourceName) or nil
    return (id and TITLE_BY_ID[id]) or (name and TITLE_BY_NAME[name]) or nil
end

local function localizeOptionFields(options)
    local modMap = OPTION_FIELD_KEYS[tostring(options.modOptionsID)]
    if not modMap then return end
    local isChinese = languageName() == "CN"
    for _, option in ipairs(options.data or {}) do
        local fieldMap = option and modMap[tostring(option.id)] or nil
        if fieldMap then
            local originals = ORIGINAL_OPTION_FIELDS[option]
            if not originals then
                originals = {}
                ORIGINAL_OPTION_FIELDS[option] = originals
            end
            for field, mapping in pairs(fieldMap) do
                if originals[field] == nil then originals[field] = option[field] end
                local originalValue = originals[field]
                local key = nil
                if isChinese then
                    if tostring(originalValue) == mapping.source then
                        key = mapping.key
                    else
                        for _, alt in ipairs(mapping.alts or {}) do
                            if tostring(originalValue) == alt.source then key = alt.key break end
                        end
                    end
                end
                if key then
                    option[field] = getText(key)
                else
                    option[field] = originalValue
                end
            end
        end
    end
end

local function localizeRowTexts(options)
    local modMap = ROW_TEXT_KEYS[tostring(options.modOptionsID)]
    if not modMap then return end
    local isChinese = languageName() == "CN"
    for _, row in ipairs(options.data or {}) do
        local field = row and row.type == "title" and "name" or (row and row.type == "description" and "text" or nil)
        local typeMap = field and modMap[row.type] or nil
        if typeMap then
            local originalValue = ORIGINAL_ROW_TEXTS[row]
            if originalValue == nil then
                originalValue = row[field]
                ORIGINAL_ROW_TEXTS[row] = originalValue
            end
            local key = typeMap[tostring(originalValue)]
            row[field] = isChinese and key and getText(key) or originalValue
        end
    end
end

local function localizeComboValues(options)
    local modMap = COMBO_VALUE_KEYS[tostring(options.modOptionsID)]
    if not modMap then return end
    for _, option in ipairs(options.data or {}) do
        local valueMap = option and modMap[tostring(option.id)] or nil
        if valueMap and option.type == "combobox" then
            local originals = ORIGINAL_COMBO_VALUES[option]
            if not originals then
                originals = {}
                ORIGINAL_COMBO_VALUES[option] = originals
            end
            for index, currentValue in ipairs(option.values or {}) do
                if originals[index] == nil then originals[index] = currentValue end
                local originalValue = originals[index]
                if languageName() == "CN" then
                    local key = valueMap[tostring(originalValue)]
                    option.values[index] = key and getText(key) or originalValue
                else
                    option.values[index] = originalValue
                end
            end
        end
    end
end

local function localizeOptions(options)
    if type(options) ~= "table" then return end
    local id = tostring(options.modOptionsID)
    local sourceName = ORIGINAL_NAMES[options] or options.name
    if not TITLE_BY_ID[id] and not TITLE_BY_NAME[tostring(sourceName)]
        and not OPTION_FIELD_KEYS[id] and not ROW_TEXT_KEYS[id] and not COMBO_VALUE_KEYS[id] then return end
    local originalName = ORIGINAL_NAMES[options]
    if originalName == nil then
        originalName = options.name
        ORIGINAL_NAMES[options] = originalName
    end
    if languageName() ~= "CN" then
        options.name = originalName
        localizeOptionFields(options)
        localizeRowTexts(options)
        localizeComboValues(options)
        return
    end
    local translated = resolveTitle(options.modOptionsID, originalName)
        or resolveTitle(options.modOptionsID, options.name)
    if translated then options.name = translated end
    localizeOptionFields(options)
    localizeRowTexts(options)
    localizeComboValues(options)
end

local function localizeAll()
    if not PZAPI or not PZAPI.ModOptions then return end
    for _, options in ipairs(PZAPI.ModOptions.Data or {}) do
        localizeOptions(options)
    end
end

local function installMainOptionsHook()
    if Patch.mainOptionsHooked or not MainOptions then return end
    local previous = MainOptions.addModOptionsPanel
    if type(previous) ~= "function" then return end
    function MainOptions:addModOptionsPanel(...)
        localizeAll()
        return previous(self, ...)
    end
    Patch.mainOptionsHooked = true
end

Patch.refresh = function()
    localizeAll()
    installMainOptionsHook()
end

if PZAPI and PZAPI.ModOptions and not Patch.createHooked then
    local previousCreate = PZAPI.ModOptions.create
    function PZAPI.ModOptions:create(modOptionsID, name)
        local options = previousCreate(self, modOptionsID, name)
        localizeOptions(options)
        return options
    end
    Patch.createHooked = true
end

localizeAll()
installMainOptionsHook()
if Events and Events.OnMainMenuEnter then Events.OnMainMenuEnter.Add(Patch.refresh) end
if Events and Events.OnGameStart then Events.OnGameStart.Add(Patch.refresh) end
