# Reaction Trainer (反应训练)

A reflex / reaction-speed training game for Rokid Glasses, in the monochrome-green visual language.

## What it does

A direction cue (up or down arrow) appears at a random moment in the center of a 480x352 canvas. The player must press the matching direction key as fast as possible. Reaction time determines the grade; misses and wrong directions cost lives.

## How to play

- Wait for the big arrow to appear, then press the matching key as fast as you can.
- ArrowUp (swipe forward): react to an up arrow (up).
- ArrowDown (swipe back): react to a down arrow (down).
- Enter: start / restart.
- Backspace (double-tap): back / exit (handled by the runtime).

## Scoring & rules

- Reaction grade by time: PERFECT (<220ms), FAST (<320ms), GOOD (<450ms), SLOW otherwise.
- Points = grade base (120/90/60/30) + streak bonus. A hit raises the streak; level rises every 8 hits.
- Wrong direction or timeout: lose 1 life, streak resets.
- False start (pressing while waiting): streak resets and a small score penalty; no life lost.
- 3 lives; game ends at 0. Shows score, streak, best streak, average reaction time.

## Technical

- Single-file Page: `pages/game/game.ink` (canvas rendering + DOM HUD + all logic).
- Canvas via `wx.createCanvasContext` + `requestAnimationFrame`; starfield, glow, particle bursts, shockwave rings.
- No special permissions required.
