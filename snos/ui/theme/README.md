# The look: a work permit pinned over the evening

- Palette: warm ink panels, bone text, dust for what matters less, and one hazard orange that only marks what is chosen, on or the way forward.
- Type: Alumni Sans in capitals shouts like a stencil on a machine; Fira Sans Condensed explains; IBM Plex Mono captions like the typed fields of a permit.
- Shapes: flat plates with one corner cut off at the bottom right, hairlines instead of shadows, hatching only where something is still missing or being taken down.
- Motion: 160 to 240 ms, things slide in from the side they belong to and settle; a pressed plate turns orange at once.
- Every number lives in `look.gd`; `tools/make_theme.gd` writes `theme.tres` from it. The theme hangs on the top controls of the scenes, not in the project settings: there it is read before the first import has made the fonts, and the build stops.
