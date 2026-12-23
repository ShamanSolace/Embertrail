# Character creation

The screen copy is final. The strings are the `char_create_*` keys in `data/ui.json`. The game does not keep a second copy.

- Title: Who walks the trail?
- Intro: Set down who you are before the first fire is lit.
- Name label: Your name. Prompt: Write the name you will carry. Placeholder: A name for the trail.
- Empty name: A name is needed before the trail begins.
- Body label: Body. Prompt: Choose a body type.
- Body types, exactly: Body type 1 and Body type 2. No gendered word is used.
- Tooltip: Changes only how your traveller looks. Any body type can take any class.
- Class prompt: Choose your class. Hint: Every class is open to you, whichever body type you choose.
- Preview label: Your traveller.
- Confirm: Begin the trail. Back: Back.

The new-game warning is on the title, and only when a save already exists:

- Starting a new game will replace your saved season. Begin again?
- Begin again
- Keep my save

The player types a name. The game does not assign one. No pronoun is stored. Lines address the player as you, by the typed name, or by class.

Body type 2 uses the same approved sprite, set 2 pixels lower. There is no second approved sheet per body. Rogue, Ferryman, and Graveyard Keeper use placeholder silhouettes at the approved frame size, and that offset is not applied to those drawings.

There is no anchor step on this screen. The personal-anchor song bonus stays in `data/balance.json` and does not fire until something sets an anchor later.
