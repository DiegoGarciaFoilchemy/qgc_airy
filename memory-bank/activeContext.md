# Active Context

## Current focus

Boat switch is implemented. The CMake option `QGC_BOAT` selects the display page set: `GERRIS` (default) or `AIRY`. Pass one and part of pass two of the removal work are complete and verified. Follow Me and ADSB are gone. The analyze tools stay, because the crew uses them.

## Recent changes

- Airy `Page3` gained an `FCB_SIM_MAX_V` panel and publishes `Vehicle::manualFoilControlActive` while manual foil control is engaged. The message path stays for now. The `FCB_SIM_MODE` switch and the six `FCB_SIM_*` surface parameters are not wired.
- The sidebar mode display shows `MANUAL` in amber while `manualFoilControlActive` is true. This is display only. The vehicle flight mode does not change.
- Airy `Page1` hides the foil angles and the interceptor graphic while `manualFoilControlActive` is true, the same display as a disarm.

- Airy `Page4` is now a status panel. Six cards show the ultrasonic starboard sensor, the ultrasonic port sensor, the motion sensor, the speed over ground, the inputs and the boat heave. Each card shows a state and its values. State byte 255 reads NOT OK.
- New fact `sog` in `VehicleFactGroup`, filled from `BOAT_SPEED.sog`. `groundSpeed` still carries `control_speed`, so Page1 and Page2 do not change.
- Five last-seen facts in `VehicleFactGroup` stamp each received message. Page4 treats a message older than 3 s as NOT OK and hides the value. This catches a stopped stream and the default 0 value before the first message.
- Text on the four card pages, `Page2` and the two Gerris `Page1` labels is 15 percent larger through a `_fontScale` constant. Card and slider sizes do not change.
- Following seas cycle moved to QML: `Vehicle::followingSeasOn(int newState)` now only sends `MAV_CMD_FOLLOWING_SEAS` with the requested state and the current wave state. The `OFF` / `NORMAL` / `HIGH` cycle lives in the `followingSeasIndicator` mouse area of both boat sidebars.
- Boat switch: `src/FlightDisplay/Gerris` and `src/FlightDisplay/Airy` each hold a `FlyView.qml`, `Page1.qml`, `Page3.qml`, `Page4.qml`. `Page2.qml` and `Page5.qml` are shared because they are identical on both boats.
- `src/FlightDisplay/CMakeLists.txt` reads `QGC_BOAT` and registers the selected boat files with `QT_RESOURCE_ALIAS`, so the QML types keep their root names. Switch with `cmake -DQGC_BOAT=AIRY` and recompile.
- `InterceptorDeploy.qml` restored to `src/FlightMap/Widgets` from the `airy` branch. `vesselBow.svg` restored to `src/FlightMap/Images` with alias `VesselBow.svg` in `qgcimages.qrc`, because Airy enables `Page2`.
- The Airy `FlyView.qml` lost its `import Viewer3D` and `import QtLocation` lines, because both modules are off or removed on this branch.
- Sidebar split per boat: `Gerris/GerrisFlyViewToolBar.qml` and `Airy/AiryFlyViewToolBar.qml` hold the toolbar copy. Each `FlyView.qml` instantiates its own type. The type names differ, so no name clash with the old `src/QmlControls/FlyViewToolBar.qml`, which stays in the tree but is no longer used.
- Finding: `src/QmlControls/FlyViewToolBar.qml` was byte-identical on both branches, so the two boat copies start identical. Edit the boat copy to make a sidebar differ.
- The real sidebar difference was inside the status panel. Commit `9103195c8` replaced the old `OFF` / `ON` text, the stock arming checks and the fixed 48 px label with the newer `READY` / `NOT READY` / `FOIL` text and the boat state facts. The Airy boat keeps the old panel: `Airy/AiryMainStatusIndicator.qml`, taken from commit `d2ee65b8`. The Airy toolbar uses the type `AiryMainStatusIndicator`. The Gerris boat keeps the shared `src/QmlControls/MainStatusIndicator.qml`.
- Pass one: 3D viewer off, fonts trimmed, translations limited to Spanish, ArduPilot images dropped. See `progress.md`.
- Pass two, part one: Follow Me and ADSB removed.
- Maps switched off at startup: the hidden `PlanView` and its `FlightMap` are gone, so no tile cache and no tile requests.

## Active decisions

- Keep the analyze tools: MAVLink inspector, MAVLink console, log download and geotag.
- Keep the component information download. The Gerris firmware supplies parameter metadata through `COMPONENT_INFORMATION`, so the FTP download and `QGCCompInfoFileDownloadCache` stay.
- Keep Mock Link and PX4 log transfer. The crew uses both, and log transfer needs `FTPManager`.
- Keep `src/UI/toolbar`. The live bar uses `FlightModeIndicator` and `MainStatusIndicator`.
- Keep the PX4 plugin. It is the only firmware plugin while ArduPilot is disabled.
- Keep English and Spanish.
- Remove in passes. Resources first, then small subsystems, then maps, then mission planning.
- Set the option in the CMake cache as well as in `CustomOptions.cmake`. An existing cache value overrides the new default.

## Next steps

1. Optionally delete `src/MissionManager` and `PlanViewSettings`, which are inert now.
2. Run a full functional test on the ship computer: links, parameters, setup pages, Gerris pages.
3. Review the remaining Qt modules in the deployment for more savings.

## Open questions

- Does the Gerris crew use the analyze tools, the joystick or a camera?
- Does the crew need any language other than English and Spanish?
- Does the map ever show on a secondary screen?

## Patterns and preferences

- A handler for the auto-generated notify signal of an underscore property needs a capital letter after the underscore. `_activeVehicle` uses `on_ActiveVehicleChanged`. When the name is uncertain, call a function from the places that change the value instead of using the handler. The QML cache compiler accepts a wrong name, so the error only shows at launch.

- Edit the build options first. Use the existing `#ifdef` guards.
- Keep the Gerris pages untouched.
- Measure before and after each pass with the object `size` method described in `techContext.md`.
