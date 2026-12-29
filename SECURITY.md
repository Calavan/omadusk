# Security

A lock screen guards your computer, so please report problems with care.

**Report privately** with [GitHub's private report form](https://github.com/Calavan/omadusk/security/advisories/new). Please do not open a public issue for anything that shows the desktop, skips the password, or leaks what is typed.

Say which version of OmaDusk and Omarchy you use (`omarchy version`), what you did, and what happened.

## Go back to Omarchy's lock at once

    omarchy plugin disable io.github.calavan.omadusk && omarchy restart shell

## What it can and cannot do

- Two files touch your password, and both are Omarchy's with small changes: `Service.qml` checks it, and `LockView.qml` has the field. The code that takes your typing is word for word Omarchy's. The originals are on every PC with Omarchy, in `/usr/share/omarchy/shell/plugins/lock/`; compare them with `diff` to see every changed line. `stock.sha256` has the checksums of the ones this version was made from.
- The code that draws the screen gets the number of characters typed, never the characters.
- The effects are small programs for the graphics card, compiled in advance: each `shaders/*.frag.qsb` comes from the `.frag` beside it. On every push, the [Shaders check](https://github.com/Calavan/omadusk/actions/workflows/shaders.yml) compiles them again with a fixed compiler and fails unless they are the same byte for byte. With `qt6-shadertools` 6.12.1 you can do that yourself: `dev/compile-effects.sh check`.
- It makes no network connections. One button in the app opens a page in your browser.
- Like every Omarchy plugin, it runs without a sandbox. A listing in Omarchy's marketplace is not a security review.
