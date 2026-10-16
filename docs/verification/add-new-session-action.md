# New session verification

Local macOS development host, 2026-10-16.

## Behavior and implementation

The accessible New session control replaces the terminal inside the same popup. Empty, reliably idle sessions replace without asking. Active, starting, uncertain, input-waiting, background, suspended, and draft-containing sessions require confirmation. Cancel preserves identity, output, work, and the unsubmitted command; popup actions use an integrated confirmation panel and return terminal focus on cancellation. Cancel is focused by default. Hiding the popup cancels a pending inline action. Command–Q and application-menu Quit retain a native dialog above the popup.

The terminal adapter owns replacement. Intentional shutdown suppresses automatic shell-exit replacement; repeated requests are ignored until shutdown and fresh launch finish. Both automatic shell exit and explicit replacement rebuild the terminal through the same owner. Approval is checked against session identity before stopping; main-queue coordination prevents a stale approval from replacing another session. Shutdown uses the existing asynchronous PTY hangup and shell-reaping path, respecting detached and protected work. App quit during replacement prevents relaunch.

A failed fresh launch leaves an error in the popup and an enabled New session control for retry. The popup can still be dismissed normally, and dismissal never requests replacement.

Input invalidates prompt emptiness even while background work runs, so a background exit cannot make an existing draft disposable. Integration cannot prove that an edited or canceled line is empty until subsequent structured activity; this conservative uncertainty can cause an extra confirmation.

## Evidence

The 13-test Swift suite passes, including the new draft-after-background-exit regression. Existing shutdown fixtures cover foreground, background and paused jobs, nohup protection, fully detached daemons, unrelated processes, missing integration, and shell reaping.

The original feature’s final full native app-bundle run passed before the inline follow-up below. Native checks cover idle replacement, duplicate requests, new identity, button availability, popup visibility and focus, cancellation and execution of an intact draft, the actual inline confirmation controls and native Command–Q dialog, approved draft disposal, input-waiting/background/suspended cancellation and replacement, detached and unrelated process survival, replacement races, launch-failure retry, and existing clipboard, resize, hide/reopen, automatic-exit, and quit behavior.

An initial full native run hit an intermittent post-exit clipboard assertion; the subsequent full run passed. A later extended run exposed an intermittent combined popup/focus assertion; the final run passed individual button/popup checks and bounded terminal-focus observation. These earlier intermittent failures remain recorded rather than being treated as proof of a specific product defect.

The debug Menu Bar Terminal.app bundle builds successfully and passes strict code-signature verification. OpenSpec strict validation and whitespace checks pass.

## Pre-storage boundary

No output is archived by this increment. Replacement discards the old display buffer; the active-work confirmation explicitly says output will not be saved. README documents that limit. The existing persist-session-transcripts design, under “New session storage integration,” owns durable save before irreversible replacement, retaining a live shell on initial save failure, draining and committing final shutdown output, and preserving recovery data if archival fails after exit. This implementation introduces no storage or archival claim.

The graph update is AST-only. Three existing JSON configuration files produce zero nodes; semantic document extraction and community relabeling are separate operations.


## Inline confirmation follow-up

Quit from the popup and New session now show an integrated confirmation panel instead of NSAlert. The compact floating menu-style prompt anchors above the clicked footer button, with rounded translucent material, a shadow, a separator, and stacked action rows. The footer and running terminal stay visible at the same size. Clicking elsewhere cancels the pending action. It offers explicit Cancel/approve buttons and defaults focus to Cancel. Only native termination routes (Command–Q and application-menu Quit) use the native quit dialog. An inline Quit approval is bound to its session identity. It finishes asynchronous PTY teardown before requesting final app termination, without presenting a second dialog. This avoids entering AppKit’s nested termination loop while descriptor cancellation is pending. A native quit request cancels a pending inline action before making its own decision.

Native checks exercise inline New session cancellation and approval, dismissal cancellation, popup Quit cancellation, deferred Quit approval, and preserved native-dialog behavior. The 13 core tests pass; the focused native follow-up also passes using scripts/check-popup.sh --confirmations-only. This includes actual inline Quit approval and asynchronous reaping, cancellation, draft approval, dismissal, and native Command–Q confirmation while inline Quit is pending.


The broader follow-up UI suite reached and passed the inline-action assertions, then crashed in the existing clipboard fixture after automatic shell exit because its terminal view no longer had a window. The focused suite isolates confirmation acceptance from that intermittent desktop/clipboard fixture. A native termination-loop stall found during verification was resolved by completing inline Quit cleanup before requesting final app exit. The updated app bundle builds and passes strict signature verification.

Compact-footer follow-up: focused native confirmation checks pass, including assertions that the live terminal remains attached and visible and that confirmation controls do not overlap its bounds. The app bundle rebuild and strict spec validation also pass.

Liquid Glass follow-up: floating confirmations use native regular NSGlassEffectView on macOS 26+ and a translucent material fallback on earlier supported systems. The anchor, compact footprint, visible terminal, and confirmation safety behavior stay the same.

Glass readability refinement: use the regular glass material to diffuse background text, keep the surface static, remove the covering tooltip, and suppress heavy button focus rings while preserving keyboard focus and accessibility help.
