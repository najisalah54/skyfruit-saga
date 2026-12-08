# Input bindings

Players rebind Interact and the Creative inputs, so prompts and docs never name a physical key. The HUD and world prompts show each player's own binding.

## Power keys

All power keys use **Input Trigger devices** bound to Creative input actions. One Input Trigger per key, with **Consume Input** on so the input does nothing else.

| Power | Creative input | HUD label (max 24 chars) | Mobile |
|---|---|---|---|
| Fruit power | Custom 13 | Fruit Power | On-screen button "Fruit Power" |
| Ascension | Custom 15 | Ascension | On-screen button "Ascension" |
| Technique 1 | Custom 9 | Technique 1 | On-screen button "Technique 1" |
| Technique 2 | Custom 10 | Technique 2 | On-screen button "Technique 2" |
| Technique 3 | Custom 11 | Technique 3 | On-screen button "Technique 3" |

Input Triggers round-trip through the server (up to about 1 s), so every power gives instant local feedback (the wind-up flash) on press.

## World actions

Everything else is an interact prompt on the object, never a cursor menu:

| Action | Prompt | Interact time |
|---|---|---|
| Eat a fruit | "Eat {fruit}" | 0.5 s hold (it replaces your fruit) |
| Star Shrine upgrade | "Upgrade fruit" | instant |
| Star Shrine swap | "Swap fruit" (cycles through the Fruit Vault) | instant |
| Star Shrine release | "Release fruit" | 1.5 s hold, plus a 5 s lock so a long hold never releases two fruits |

Results of shrine actions show as a toast at the top of the screen (crimson when refused).

## Test status

- **PC (keyboard and mouse):** tested. The fruit power fires, the cooldown blocks a second press, and the HUD counts down. All world prompts tested, including players who have Interact on the scroll wheel (rolling the wheel completes a hold).
- **Controller:** not tested on real hardware. A simulated controller input reached the right action but did not fire the trigger in a keyboard-and-mouse session. This needs a real controller.
- **Mobile:** not tested. No phone with Fortnite is available yet.
