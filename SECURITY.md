# Security

A lock screen guards your computer, so please report problems with care.

**Report privately** with [GitHub's private report form](https://github.com/Calavan/omadusk/security/advisories/new). Please do not open a public issue for anything that shows the desktop, skips the password, or leaks what is typed.

Say which version of OmaDusk and Omarchy you use (`omarchy version`), what you did, and what happened.

## Go back to Omarchy's lock at once

    omarchy plugin disable io.github.calavan.omadusk && omarchy restart shell

## What it can and cannot do

- Your password is checked by Omarchy's own code. `dev/stock/` has the original, and `diff dev/stock/Service.qml Service.qml` shows every changed line.
- The code that draws the screen gets the number of characters typed, never the characters.
- It makes no network connections. One button in the app opens a page in your browser.
- Like every Omarchy plugin, it runs without a sandbox. A listing in Omarchy's marketplace is not a security review.
