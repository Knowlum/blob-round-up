# Blob Round-Up

A short multiplayer party game for Roblox. Up to 5 players share a round arena, blobs pour out of three doors, and everyone races to scoop them up before the clock runs out. Swing at a rival instead and you knock blobs out of their hands.

## How to play

| Action | Keyboard | Mobile | Gamepad |
|---|---|---|---|
| Move | WASD or arrow keys | Thumbstick | Left stick |
| Swing | Space or left click | On-screen Swing button | X |

- **Catch:** swing your spoon at a blob in front of you (7 studs ahead, 6 wide) to scoop it up.
- **Bonk:** with a rival in front of you and no blob, the spoon becomes a giant mallet and comes down overhead. If they are still there when it lands, they spin in a daze for 1.5 s and drop up to 2 blobs, which run off again. Watch for the raised mallet and step away.
- **Doors:** blobs pour out of three double doors. Anyone standing in front of a door when it swings open is shoved back and stunned.
- **Fair play:** a short cooldown between swings, 3 s of blinking immunity after a stun, and if a blob and a player are both in front of you, the catch wins.
- **Score:** a match is 3 rounds; the blobs you hold at the end of each round add up. The number over each head is that player's match total so far. The best total takes the Winners board. Equal scores share a place. The winner sees a spinning yogurt with light beams above the board. The board stays up until any player presses Back to Lobby, which takes everyone back to the lobby.

Characters spawn spread on a ring around the bowl, facing the center. Players gather in the lobby: a card with the player list, a ready toggle for each player, the rules and a Start Match button that any player can press.

Each round starts with a short "Round N Get Ready!" countdown and lasts 90 s, or until the last free blob is caught. The screen border pulses during the last 3 seconds.

## How it works

The server owns every rule. A client only says "I swung"; the server checks the cooldown, the stun, the round state and the swing area, then decides between catch, bonk and miss and broadcasts the result for the effects.

- **Swings** check the area every frame for a short window instead of once, so a blob entering the spoon's path during the swing is still caught despite network delay. A bonk is decided at the moment the mallet lands, which gives the target a chance to dodge.
- **Animations start on the press.** The client runs the same area check as the server (`SwingArea`) to guess catch or bonk and plays that swing at once; the server relays the guess so everyone sees the same swing. A spoon swing can only catch and a mallet swing can only bonk, so what players see always matches what happens; the server still decides hit or miss on its own. The mallet reaches farther than the spoon, and on a bonk the server allows a little extra distance for network delay.
- **Lag compensation:** other players are drawn slightly in the past on every screen (Roblox smooths their movement, and the network adds its own delay). The server keeps the last 0.6 s of every character's position and judges a bonk against where the target was when the swinger saw it: their ping plus 0.18 s back, never more than 0.4 s, so a laggy player cannot hit someone who has long moved away.
- **Poses are procedural:** the hop, the swing and stun poses and the stun spin are joint offsets written each frame, no animation assets.
- **Blobs** are moved by the server: they wander, hop in fright when a player comes close, flee from the nearest player while turning off walls, and calm down when left alone. They steer around walls and props with spherecasts, so corners can trap them.
- **Input** uses the Input Action System: one `PlayContext` with `Move` and `Swing` actions and bindings for keyboard, gamepad and touch. A press that comes in the last 0.15 s of the cooldown is kept and fires the moment the cooldown ends, so fast clicking never loses a swing.
- **Participants:** every system loops over one list, `Participants`, instead of over the players directly. It holds the players plus any character model tagged `Participant`, so a scripted character can join the lobby, play the rounds and be ranked like a player. The published game has players only; the local test bots described in the appendix use this.
- **Shared state** lives in attributes: the round state, round number, end time and results on `Workspace`; stun and immunity times and the match total on each participant. Held blobs are `leaderstats`.
- **The camera** is fixed above the arena like a party-game board.
- **Falls** never kill: a character that drops below the bowl is put back on the spawn pad.

## Project layout

```
default.project.json            Rojo project for live sync
build.project.json              full build: the project plus the art models
src/shared/Config.luau          every tuning number
src/shared/SwingArea            the swing area test, shared by server and client
src/shared/Participants         players plus tagged character models, one list for every system
src/server/RoundManager         lobby, matches of 3 rounds, timer, end conditions, results
src/server/Swing                swing rules: cooldown, catch or bonk, results
src/server/History              recent positions of every character, for lag compensation
src/server/SwingService         passes client swing requests to Swing
src/server/BlobAI               wander, scare, flee and release for every blob
src/server/Doors                opens the doors, pushes and stuns players in the way
src/server/PlayerData           held blobs, stun state, leaderboard
src/server/PlayerSetup          walk speed, no jumping, spawn on the ring
src/server/SpawnRing            spawn places spread on a ring around the bowl
src/client/Input                move and swing actions, mobile button, swing guess
src/client/Spoon                the spoon and mallet drawn for every player
src/client/Pose                 hop, swing, wind-up and stun poses
src/client/Turning              faster turning toward the move direction
src/client/Doors                door animation and the push
src/client/Camera               fixed overhead camera
src/client/HUD                  timer, counters, results screen, winner yogurt
src/client/Lobby                lobby card: player list, ready toggles, rules, Start Match
src/client/RoundFX              round-end and get-ready sequence
src/client/Music                gameplay music (set track per round), a fanfare on the Winners board (a winner sting for 1st place) then a loop until Back to Lobby, lobby music, and the kitchen ambience
src/client/Effects              catch and bonk feedback, stun stars, immunity blink
src/client/Help                 how-to-play card
src/client/Rules                control rows shared by the lobby and help cards
src/client/Sounds               sound effects: buttons, help card, stun, swings, catch, bonk hit, bonk miss, footsteps, button hover, immunity end, blob release, blob scared, blobs dropped, round letters, mallet windup, round end, 3-2-1-GO countdown, last-seconds ticks
src/client/Footsteps            yogurt footsteps in place of the default running sound
src/workspace/Arena.model.json  yogurt-bowl arena, generated by tools/gen_arena.py
3D/final/*.rbxm                 art models: arena props, breakfast table scene, spoon and mallet
```

## Build and run

Requires [Rojo](https://rojo.space) 7.

```
rojo build build.project.json -o BlobRoundUp.rbxlx
```

Open the place in Roblox Studio and press Play, or run `rojo serve` and connect from the Rojo plugin for live sync. To try several players on one machine, use Test → Clients and Servers.

The arena is generated: edit `tools/gen_arena.py` and run `python tools/gen_arena.py` to rewrite `src/workspace/Arena.model.json`.

The art meshes are uploaded Roblox assets. Their models are saved from the place into `3D/final/`: `PropModels` (yogurt floor, fruit and shortbread props, which collide with their own meshes), `SceneModels` (the breakfast table around the bowl) and `ToolModels` (spoon and mallet). `build.project.json` adds them to the build; `rojo serve` uses `default.project.json`, so live sync never touches the art in the place. A place built with `default.project.json` alone has no props, no table and no spoon or mallet. Keep `build.project.json` in sync with `default.project.json`: it only adds the three art entries.

## Appendix: local tools (not in this repo)

Some tools are kept on the development machine only. They never ship in the published game.

- **Test bots.** Scripted players that join the lobby, play full matches and rank on the Winners board next to a human player, all in one Studio play session. Each bot has a personality: one only chases blobs, one bonks rivals who come close, one switches to the nearest blob or rival on the fly, and one runs at random and swings at anything. They have reaction times, sloppy swings and side-step dodges, and can play matches on their own back to back. They are used for gameplay videos, balance tests and bug hunting.
- **Match stats and recorder.** Per-match counts for every player (swings, catches, bonks and misses, stuns, blobs stolen and lost) and a 20 Hz recording of positions and events. The recording of a human player's presses was used to find why bonks missed, and the network measurements behind the lag compensation above.
- **Dev project.** A second Rojo project adds these scripts to the place for testing; the normal `default.project.json` leaves them out. The bots only run inside Studio.
- **Design notes.** The game design document and the playtest reports.
