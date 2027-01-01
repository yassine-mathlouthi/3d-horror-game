# Vale house dialogue

`voices.json` holds the lines in playback order. Each ID has an English and
Arabic Ogg file in `en/` and `ar/`. `timings.json` gives the start of each
line in seconds from the beginning of that locale’s file, including effects.
Keep the IDs and line counts in sync when replacing a performance. The phone
seeks by line and the journal seeks by groups of four lines.

The current voices are synthetic (Microsoft neural voices via edge-tts).
The game plays local files offline.

The playback deck uses **PSX shaders and Found Footage props by LESED**
([lesed.itch.io](https://lesed.itch.io), [license](lesed/LICENSE.txt)).
The models share a single external texture atlas. `tape_deck.gd` uses line
indices from `REVEAL_LINE` to time CRT interference against each language’s cues.

| Part | English | Arabic | Direction |
| --- | --- | --- | --- |
| Adrian | Guy | Shakir | Controlled during the test, panicked at the end; exhausted on `last`, detached on `zero`. |
| Entity | Guy | Shakir | Same speaker, with a modulated echo on `freedom`. |
| Margaret | Jenny | Salma | Frightened, with less interference on each call. |
| Emily | Ana | Zariyah | Soft, raised pitch after the nursery recording. |
| Emergency announcer | Ryan | Hamed | Formal, through narrowing layers of static. |
| Pursuer | Guy | Shakir | Quiet plea between heavy breaths. |

Run `godot --headless --path . res://tests/story_routes.tscn --quit-after 900`
after importing replacement recordings. Check the final success message
as well as any script errors.
