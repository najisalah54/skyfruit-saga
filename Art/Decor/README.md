# Skyfruit Saga decor kit

Our own decor for the islands, in the Art Bible's "Starlit Storybook" style: the Skyfruit Saga logo and emblem,
the main characters (Skysailor, Kitsu, Elder Haru, Captain Rust, Commander Vell) and pieces to dress the world
with them. Everything is drawn by code, so it can be changed and rebuilt.

| File | What it does |
|---|---|
| `art.py`, `chars.py` | Palette, logo, emblem and the five characters as SVG drawing code |
| `build_decor.py` | Builds all 35 textures into `Textures/` (needs Python 3 and Node with Playwright) |
| `make_decor_meshes.py` | Writes the 17 meshes into `Meshes/` |
| `import_decor.py` | In UEFN: imports textures and meshes, makes one material per picture |
| `place_decor.py` | In UEFN: dresses Harbour Town; `put_decor()` places single pieces (landmarks) |

Pieces: 6 banners (logo, Cloudhaven, Kitsu, Skysailor, Rust crew, Eclipse Order), 6 posters, 6 shop signs,
5 character cut-outs, festival bunting, a crate, the plaza medallion, the harbour mural, Kitsu's paper charm,
the logo, the emblem and the Eclipse mark. Props with depth, put together by `place_decor.py`: sign post, banner
pole, notice board, market stall with a striped awning, paper lanterns and Skyfruit (wood, awning, lantern and
fruit textures). Poster textures are square (stretched); `SM_Decor_Poster` restores
their shape.

Not yet tested in the editor: `import_decor.py` and `place_decor.py`. If text shows mirrored after import,
set `MIRROR = True` in `import_decor.py` and run it again.

Fonts: Titan One and Baloo 2 (SIL Open Font License, see `fonts/`), used only to draw the textures.
