# Bluetooth true state (Omarchy plugin `praxis-dev.bluetooth-true-state`)

Public, open source. A `service` plugin: `Service.qml`, no window, no settings.
Keep personal details out of code, commits and the README.

The cause is in Quickshell, `src/bluetooth/bluez.cpp` and
`src/dbus/properties.cpp`: an adapter's `PropertiesChanged` subscription is
made after its `InterfacesAdded` was handled, and a `Powered` change in between
is lost. When Quickshell fixes that, this tweak is not needed any more.

## Rules

- Write the shell's value only from a value just read from BlueZ, and only
  after the same disagreement was seen twice. Never from a guess: a wrong
  write turns the user's Bluetooth off or on.
- `adapter.state` (BlueZ `PowerState`) can be stale the same way and is not
  corrected: it cannot be written. Omarchy's panel does not read it.

## Trying it

`dryRun: true` logs what would be corrected and writes nothing; `readCommand`
replaces the reading of BlueZ (for example `["echo", "b false"]`). Load the
service from a `shell.qml` of its own with `qs -p`, so the live shell is not
touched. Never fake a reading without `dryRun`.
