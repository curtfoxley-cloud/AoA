# Speed and size

`tools/profile.gd` times the parts of a frame. It times the processor only. We have not measured a real Steam Deck or a graphics card.

- **Soldiers.** A regiment is redrawn less often if it stands still, if it is out of view or if the camera is high. Nothing is redrawn while time is stopped. With 19 regiments on our test machine, this cut the soldiers' part of a frame from 4.7 to 2.3 thousandths of a second.
- **Picture.** `view/pace.gd` watches the length of each frame. If the machine is too slow, it draws the 3D field with fewer points. Text and the map do not change.
- **Frames.** The game draws at most 60 frames a second, to save the battery.
- **Pictures.** Sheets are saved as WebP at quality 0.82 with the slowest, tightest method. A full import takes about seven minutes.
- **Browser.** The engine travels packed with gzip, and the page unpacks it.
