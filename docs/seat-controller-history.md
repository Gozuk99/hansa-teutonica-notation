# Proposal: Record who controls each seat in an HTN game

Status: proposed for discussion. The examples below describe a possible
extension; the current spec does not assign meaning to these headers.

Online tables can start with bots to fill empty seats. They can also start with
all humans and hand a seat to a bot when someone disconnects or leaves. A human
may reconnect and take it back. The moves, pieces, score, and turn order all
still belong to the same seat. What changes is **who makes the decisions**.

This proposal records the starting controllers and the exact replay point of
each handoff. It does not change the rules, add a new kind of move, or decide
when an online host should substitute a bot.

## Seats are stable; colors and names are presentation

Seat numbers already identify players in HTN. Controller attribution should use
those numbers, not a name or color. One viewer could render seat 3 pink or
rainbow while another renders the same seat yellow. The two viewers should
still read the same record and agree on every action and handoff. Existing
optional seat names and colors can stay as they are; neither is needed for
controller tracking.

## What to record

The proposed header spellings are illustrative and open to review:

| Header | Proposed meaning |
| --- | --- |
| `Controllers` | Starting controller by seat, for example `[Controllers "1:human 2:human 3:ai"]`. Write it once; no per-move label is necessary while control stays the same. |
| `ControlChanges` | Chronological list of handoffs, for example `[ControlChanges "43.1:3=ai 49.1:3=human"]`. Each entry is `anchor:seat=controller`; the new controller applies **before** the addressed decision. |

Use `human`, `ai`, and `unknown`. An omitted seat or a legacy record without
this metadata means unknown, not human. An explicit `human` change ends the
bot segment; no second seat is created. The online host records actual control
changes, not merely a dropped connection or the fact that a bot was offered.
If nobody on the seat acted between a disconnect and a reconnect, there is no
bot decision to attribute.

### Replay anchors, not wall-clock times

An anchor is relative to the recorded game, not a timestamp:

- `T.N` means immediately before the Nth top-level gameplay item in numbered
  turn T. Number from 1 and ignore comments and annotations. A parenthesized
  response counts as one item at the level where it follows the triggering
  action. A handoff can name a seat other than that turn's active seat.
- `T.N.S` means immediately before the Sth written step inside that item,
  for sequences such as a displacement response. Before the first response
  step, the item or first-step anchor reaches the same point.
- A choice bundled inside a single item may not have a separate token. If
  precise attribution is needed there, use a named decision anchor rather
  than labeling the entire item as bot play. For example, proposed
  `T.N.permanent` means before the use-or-decline decision for the permanent
  bonus on claim N, not before the route claim itself. Agree on named anchors
  and their replay boundaries before standardizing them. Do not silently
  round a mid-item handoff back to the start of the action.

A controller stays in effect until that seat's next handoff. The anchor
identifies the replay boundary; the seat identifies whose control changed.
Keep this in machine-readable metadata rather than a comment: HTN's normal
canonical writer discards comments. Headers also let current readers ignore
the extension and still read the same moves.

Normal formatting and comment removal must not move an anchor. If an editor
inserts or removes gameplay items, it must update affected anchors, just as it
must update references after editing a numbered transcript. If a handoff is
known but the relevant decision was not recorded, do not invent an exact
anchor.

## Examples

### 1. Three players: two humans and one bot from start to finish

`[Controllers "1:human 2:human 3:ai"]`

Seat 3 has ordinary turn lines, just like seats 1 and 2. With no
`ControlChanges`, its responses on other turns are also bot decisions. A
reviewer can filter for human decisions without throwing out the whole game.

### 2. Four humans start; seat 3 drops and later reconnects

`[Controllers "1:human 2:human 3:human 4:human"]`

`[ControlChanges "43.1:3=ai 49.1:3=human"]`

Assume seat 1 started and turn 43 is seat 3's turn. Seat 3's bot takes control
before the first decision of turn 43, after the human played their previous
turn. Turn 49 belongs to seat 1. The human regains control before its first
item, so any seat 3 response later in turn 49 belongs to the human. The seat
number, pieces, upgrades, and points never change hands in the game state.

### 3. The bot answers a displacement on someone else's turn

On turn 18, seat 2 displaces seat 3: the first item is `Dt GOT-QUE.1 -t`
and the second is `(3: Rt GOS-QUE.1 At GOS-QUE.2)`.

- `[ControlChanges "18.2:3=ai"]`: the bot makes both of seat 3's choices.
  The displacement itself still belongs to seat 2.
- Alternatively, `[ControlChanges "18.2.2:3=ai"]`: the human places the
  displaced trader and the bot chooses the extra trader's destination. A
  label attached only to the next seat 3 turn would miss both cases.

### 4. The bot answers an Income Favour offer

Assume seat 3 owns the Income Favour tile. Using the response syntax proposed
in [PR #12](https://github.com/leobalan/hansa-teutonica-notation/pull/12),
seat 2's first item on turn 26 is `I3t` and the second is `(3: ITm)`.
With `[ControlChanges "26.2:3=ai"]`, seat 2's Income remains a human
decision; the bot answers the offer for seat 3. Taking a trader or declining
should work the same way. This example illustrates the interaction without
making controller tracking depend on that PR merging first.

### 5. The handoff is inside a route claim

A human chooses a maritime route, then disconnects while the host is waiting
for the optional permanent marker decision. An anchor such as
`31.2.permanent:3=ai` would credit the claim to the human and the
use-or-decline decision to the bot. This is an example of why named decision
anchors may be needed; it is not a proposed change to claim tokens.

## Why the exact boundary matters for review and training

A handoff is a useful bookmark. Replay to immediately **before** the bot's
first affected choice, including any pending response or unresolved choice.
Then a reviewer can see what the bot did, ask a different engine to analyze
the same position without changing the imported game, or branch into new
self-play from that position. Preserve the information that was available to
the acting seat; a hindsight replay should not give the engine hidden
information it didn't have in the original game.

Example: the host knows that the bot used checkpoint v9 with Top-K 12. Its
choice might look strong, or it might be a mistake the current model should
learn to avoid. Compare it with a Top-K 5 run or a newer checkpoint from
exactly the same position. The recorded bot move is evidence of what
happened, **not** a label that says it was the best move. Likewise, human
examples can be selected per decision rather than treating an entire mixed
game as human or bot play.

Bot name, checkpoint, Top-K, epsilon, and other settings are useful optional
provenance when the host has them. They are not required to attribute a
decision, and a record must not guess missing settings or imply that Top-K
alone makes the original choice reproducible. A full game log can resolve
controller history on replay; support for standalone position snapshots can be
designed separately without changing HTN-POS in this proposal.

## Suggested acceptance tests if adopted

1. Round-trip a 2-human/1-bot game through canonical writing. Seat 3 is AI
   throughout; its gameplay tokens are identical with or without the metadata.
2. Round-trip a four-human game with AI takeover and human return. Check the
   controllers on both sides of each boundary, including responses during
   another seat's turn.
3. Replay to the pending state before a displacement response, before an
   extra placement within that response, and before an Income Favour response.
   Attribute each resulting decision to the right controller.
4. Once named anchors are agreed, test a route claim where a bot takes over for
   the permanent effect but not the claim. Check that the human still gets
   credit for all decisions made before the handoff.
5. Preserve handoff anchors when commentary is stripped and a record is
   canonically rewritten. Report conflicting or unresolved anchors rather
   than guessing. With no metadata, report unknown.

Open questions for review: Are headers the right home for this metadata? Are
turn/item/step anchors clear enough for hand-written records? Which bundled
decision points should get named anchors first? The underlying game log
should remain usable independently of those answers.
