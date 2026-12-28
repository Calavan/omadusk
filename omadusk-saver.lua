-- Lets the lock screen's moving look be the screensaver. Its launcher is found
-- before Omarchy's command of the same name, and calls that one whenever the
-- look does not ask to be the screensaver. Installed by setup.sh.
local bin = os.getenv("HOME") .. "/.config/omarchy/plugins/io.github.calavan.omadusk/saver/bin"
local path = { bin }
for entry in (os.getenv("PATH") or "/usr/local/bin:/usr/bin"):gmatch("[^:]+") do
  if entry ~= bin then table.insert(path, entry) end
end
hl.env("PATH", table.concat(path, ":"))
