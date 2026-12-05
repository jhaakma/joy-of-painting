# Local sketchbook export preview

From Data Files, run:

~~~powershell
.\MWSE\mods\mer\joyOfPainting\dev\preview_export.ps1 -Open
~~~

This calls the production Sketchbook:exportHTML method with small MWSE stubs
and the installed imagelib.dll. It uses the real canvas registrations and
the first three installed painting textures, with clearly synthetic titles,
locations and character metadata. It does not read a save or launch Morrowind.

Each run creates a new numbered book beneath
MWSE/exports/Joy_of_Painting/Preview/Character_Local_Preview/.
The HTML includes its artwork, leather cover background, Pelagiad font and
font licence. No companion files or online services are needed to view it.

Options:

- -LuaPath <path>: a compatible 32-bit LuaJIT interpreter. The wrapper looks
  for luajit.exe on PATH, then the local MWSE development interpreter.
- -SampleCount <1-30>: number of installed textures to preview.
- -OutputDirectory <path>: destination for preview exports.
- -Open: open the finished book in your default browser.

The runner checks completion, artwork count, plain pages, leather texture, font and licence.
Use a browser to check appearance and Print / Save as PDF. Print at 100% scale
with browser headers and footers off; enable background graphics for textured
leather cover. A4 and Letter portrait are the intended formats.

This verifies file export without the game. Sketchbook menu behaviour and
actual MWSE lifecycle behaviour still require an in-game check.

## High-resolution originals

New captures retain their original PNG in the existing saved/art-style folder,
named after the unique painting texture (for example, abc.dds.png). A small
JSON sidecar records capture order and the latest sketchbook-addition date.
There is no permanent archive or second collection of originals.

Max Saved Paintings still limits managed images per art style. Each new capture
evicts an ordinary image first; if every cached image has sketchbook priority,
it evicts the least recently added sketch. Same-second additions use a persisted
sequence to maintain their actual order. Removing/re-adding a sketch refreshes
its priority; opening, renaming and exporting do not. Retention history is shared
across saves, so removing one page does not erase history another save may use.

Legacy numbered PNGs count toward the limit but cannot reliably be associated
with existing paintings. Unrelated manually named PNGs are not managed or deleted.
Deleting an original cannot be undone by adding the sketch to a book.

Both exports prefer the uniquely associated original, applying the canvas mask
at the original's dimensions. Missing or corrupt originals fall back to p/.
The completion message reports high-res and standard-resolution image counts.
One temporary high-res capture exists while a new painting is being processed;
normal completion removes it, and the next capture replaces a stale scratch file.

Run native-image integration checks without the game:

~~~powershell
python .\MWSE\mods\mer\joyOfPainting\dev\test_high_res_exports.py
~~~

Use --lua <path> to choose a compatible 32-bit LuaJIT. The test creates and removes
its own temporary install. It checks retention, legacy files, reduced limits,
capture failure handling, full-resolution/rotated masks, PNG/HTML selection and
fallback pixels. It never evicts or modifies the real installation's artwork.
