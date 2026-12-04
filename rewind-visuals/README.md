# District Rewind

The iOS app loads `MyApp/DistrictRewind.html`, a self-contained resource with embedded artwork and fonts. Its screen data and player are bundled in that file.

Editable visual overrides:

- `scene.frag`: subtle animated marbling, background/foreground parallax, smaller isolated artwork, and the portal, burn and wave transitions.
- `layout.js`: artwork placement, transition assignments, the direct fries-to-experiences cut, and persona text placement.

After editing either source, run from the repository root:

```sh
python3 rewind-visuals/update.py
```

This updates the embedded shader and layout without changing embedded artwork. Commit the sources and HTML together.

For browser inspection, serve the repository locally and open `/MyApp/DistrictRewind.html`. Query parameters: `?s=9&still=1` opens a settled screen; `?t=6.5` freezes a transition halfway through. Screens 9 and 10 change directly; 6→7 uses burn, 11→12 uses portal, and 8→9 uses wave. The native iOS wrapper continues to use the same resource and message bridge.

The new background interprets the supplied warm/cool marbled reference procedurally so it can move gently without stretching a screenshot. Reduced-motion mode freezes the texture and parallax and cuts between screens.
