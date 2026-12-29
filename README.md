# Bluetooth true state for Omarchy

After a wake from sleep the Bluetooth panel can say "Turned off", with the
crossed-out icon in the bar, while Bluetooth is on and the headphones are
playing. The switch stays wrong until the shell restarts. This tweak keeps the
switch and the icon in step with the adapter.

It also brings back a Bluetooth icon that is missing from the bar for a whole
session: a shell that started before BlueZ never learns of any adapter.

## Install

```
git clone https://github.com/praxis-dev/taomarchy-bluetooth-true-state
cd taomarchy-bluetooth-true-state
./install.sh
```

The script links the folder as the shell plugin
`praxis-dev.bluetooth-true-state` and turns it on. It needs `jq`, `busctl` and
`gdbus`, which Omarchy has. A switch that is wrong at that moment is put right
within a second.

## Why the switch is wrong

The shell (Quickshell) learns an adapter's power state from BlueZ twice: once
in the message that announces the adapter, then from the change messages it
subscribes to afterwards. Some adapters (USB ones, on many laptops the
built-in one too) are reset by a wake from sleep: BlueZ drops the adapter,
announces it again as off and powers it on in the same instant. That power-on
falls between the announcement and the subscription, so the shell never hears
it.

## How it works

`Service.qml` is a shell service with no window. It listens to everything
BlueZ reports (`gdbus monitor`), on a subscription that does not depend on an
adapter being known yet. When an adapter is announced or its power changes, it
asks BlueZ for the adapter's `Powered` value (`busctl get-property`). If the
shell's value differs on two readings 0.7 s apart, it sets the shell's value
to the one read. Every Bluetooth switch and icon of the shell follows, Omarchy's
own and copies of it.

That write also reaches BlueZ, where it changes nothing: it carries the state
BlueZ reported a moment before. The tweak never turns Bluetooth on or off by
its own decision.

## The missing icon

Quickshell connects to BlueZ once, when the shell starts. At a login where the
shell is up a moment before the Bluetooth service, that fails, and the shell
has no adapter until it restarts: Omarchy's Bluetooth widget hides itself, so
there is no icon and no switch. The service sees this as "BlueZ lists an
adapter (`busctl tree`), the shell has none", on two looks three seconds
apart, and restarts the shell with `omarchy-restart-shell`, at most once per
login.

Each correction is one line in the shell's log (`qs log`), starting with
`bluetooth-true-state:`.

## Remove

```
./install.sh --remove
```

## License

MIT
