# Music

`tools/music/score.py` writes the notes, plays them with sampled instruments and saves MP3 files in `assets/music`. `view/music.gd` plays them. In a browser the page plays them (`web/index.html`), because the engine would stop the game to decode a tune.

| File | Where | Tune |
| --- | --- | --- |
| `haydn` | Title, and the 1809 map if you lead Austria | Haydn's hymn for Emperor Francis. [First played on 12 February 1797](https://en.wikipedia.org/wiki/Gott_erhalte_Franz_den_Kaiser). We wrote the notes down from memory. |
| `malbrough` | The 1809 map if you lead France | Malbrough s'en va-t-en guerre. The notes come from [an English manuscript of 1801](https://www.tunearch.org/wiki/Annotation:Marlbrouk). People said that [Napoleon liked to hum it](https://en.wikipedia.org/wiki/Malbrough_s%27en_va-t-en_guerre). |
| `lilliburlero` | The 1747 map | [Lilliburlero](https://www.flutetunes.com/tunes.php?id=121), a marching tune of William of Orange's troops. The notes join [two](https://www.mit.edu/~jcb/MOTley/dances/liliburlero-tune.shtml) [versions](https://ibiblio.org/fiddlers/LIAM_LITE.htm), so the second half is partly ours. |
| `sanssouci` | The 1757 map | Our own piece for flute and harpsichord. King Frederick played the flute. |
| `field` | Every battle | Our own piece for drums, low strings and a fife. |

The chords and the parts are ours. The Hohenfriedberg march is not used: [its first known outline is from 1795](https://en.wikipedia.org/wiki/Der_Hohenfriedberger), and the tale that Frederick wrote it is in doubt.

The instruments come from the Fluid R3 sound font by Frank Wen, released under the MIT license.
