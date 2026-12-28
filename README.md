# Slugbound Defense

An original multiplayer elemental tower-defense starter project built with Roblox Luau.

## Current codebase

- Shared game and unit configuration
- Server-side player data with DataStore saving and periodic autosaves
- Coins, Gems, XP, player levels, crystals, evolution cores and fragments
- Single and 10x summons, rarity odds and shared pity counters
- Unit inventory and equip limit
- Six server-validated placement pads and automatic tower attacks
- Tower upgrades, enemy waves, base health, Story and Infinite modes
- Merge and two-step evolution logic
- Player-to-player Epic+ unit trade requests and acceptance
- Mobile-friendly client interface

## Install the scripts in Roblox Studio / a compatible Luau editor

Create these exact instances and paths:

```text
ReplicatedStorage
└── Slugbound (Folder)
    └── Shared (Folder)
        ├── GameConfig (ModuleScript)
        └── UnitConfig (ModuleScript)

ServerScriptService
└── Slugbound (Folder)
    ├── PlayerDataService (ModuleScript)
    └── GameServer (Script)

StarterPlayer
└── StarterPlayerScripts
    └── SlugboundUI (LocalScript)
```

Copy each repository file into the matching Script, LocalScript or ModuleScript. The server creates its RemoteFunction/RemoteEvents and a simple arena with six pads if those objects are not already present.

## Important setup

1. Publish the Roblox experience.
2. In Studio, enable **Game Settings → Security → Enable Studio Access to API Services** for DataStore testing.
3. Use a separate test experience while developing.
4. Test with **Start Server** and at least two clients before enabling trading in a public game.
5. Replace the generated placeholder tower/enemy parts with your own original models when ready.

## Trade controls

Select an Epic-or-higher unit, enter the recipient's Roblox UserId in the trade field, and press Enter. The recipient selects **Accept Trade**. The server checks ownership and rarity before transferring one copy.

## Notes / next testing pass

This is a connected first playable code build, not a published or runtime-verified game. Run it in Roblox Studio and inspect the Output window. DataStore access requires a published experience and API access. Multiplayer, mobile UI sizing, save/load behavior, round balance, and trade edge cases still need live testing. The current UI trade flow sends one copy per request; add a full offer-review/confirmation screen before public release. Add original unit models, animations, sound, map art, quests, matchmaking, and exploit monitoring as the next production pass.

All game names, units and assets in this starter are original placeholders; do not import third-party copyrighted game assets without permission.
