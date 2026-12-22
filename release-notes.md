## Changes

- The menu bar panel closes when you switch to another app, like the menu bar panels of macOS. It opens and closes at once, with no animation.
- A preset that you drag to a new place glides into it when you let go.
- The Open at Login switch reads its setting from macOS in the background, so the panel opens without waiting for it.
- The copyright line in the About panel is easier to read.

Your settings and presets are unchanged.

Requires macOS 27.3 or later on Apple silicon.

The app is signed with a self-signed certificate and is not notarized, so Gatekeeper blocks the first launch. To open it, run `xattr -dr com.apple.quarantine "/Applications/Imperator EQ.app"`. Or open the app once, choose Done, and then choose Open Anyway in System Settings > Privacy & Security.
