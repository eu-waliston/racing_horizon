# Vehicle models

Place the imported fictional vehicle models in this folder:

- `comet_gt.glb`
- `vortex_r.glb`
- `apex_s.glb`
- `driftline.glb`

The catalog lives in `scripts/vehicle_catalog.gd`. Models should face local -Z and be close to real-world scale. Until GLB files are added, `scripts/car.gd` creates a procedural visual fallback so the project remains runnable.

Do not commit third-party models until their license and attribution requirements have been checked and recorded in `docs/ASSET_CREDITS.md`.
