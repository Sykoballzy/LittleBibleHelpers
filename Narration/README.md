# Narration — the voice drop zone

Recorded voice clips go in THIS folder. The app plays a clip whenever one
exists for a line and uses the system voice for everything else, so you can
record in batches and test as you go.

1. Open `NARRATION_CLIPS.csv` (repo root). One row = one clip:
   `file`, `text`, `kind`.
2. Record each `text` in ElevenLabs, using the same voice and settings for
   every clip. Save it as `<file>.m4a` or `<file>.mp3`, using the exact name
   from the `file` column, e.g. `vo_pick_a_color_first_1a2b3c4d.mp3`.
3. Drop the files here and rebuild. No code changes needed.

Recording tips:
- **Words, numbers, colors** (`word`, `number`, `color`) get joined to
  **line pieces** at runtime ("Two" + "elephants" + "Up the ramp they go!").
  Record pieces with a neutral, mid-sentence tone and trim the silence tight,
  so the joins sound natural.
- Record whole lines (`game intro`, `story step`, etc.) as complete sentences.
- If a single piece of a built line is missing, the WHOLE line falls back
  to the system voice. The app never mixes two voices in one sentence.
- Children's names are never recorded. They appear on screen instead.
- Content changed? Run `python3 tools/narration_clips.py` to regenerate the
  sheet. Lines whose text didn't change keep their file names.
- Use a plan that includes a commercial license.
