import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

// The shell learns an adapter's power state from BlueZ twice: once in the
// message that announces the adapter, then from change messages it subscribes
// to afterwards. An adapter that powers on between the two (a USB adapter
// re-registering after a wake from sleep does) is announced as off and the
// change is never heard, so every Bluetooth switch and icon shows "off" over a
// working adapter until the shell restarts.
//
// This service asks BlueZ itself whenever an adapter is announced or changes,
// and when the shell's value differs twice in a row it sets the shell's value
// to the one read. That write also reaches BlueZ, where it changes nothing:
// it carries the state BlueZ just reported.
Item {
  id: root

  // Injected by omarchy-shell (the service loader).
  property var shell: null

  // For tests: report what would be corrected without writing it, and read
  // the state with another command.
  property bool dryRun: false
  property var readCommand: null

  readonly property var adapter: Bluetooth.defaultAdapter
  // The adapter and the value of the last disagreement, to see it twice.
  property string doubtPath: ""
  property string doubtValue: ""
  property string askedPath: ""
  property int corrections: 0

  function check() {
    if (!root.adapter || reader.running) {
      recheck.interval = 300
      if (root.adapter) recheck.restart()
      return
    }
    root.askedPath = root.adapter.dbusPath
    reader.command = root.readCommand || ["busctl", "--system", "get-property", "org.bluez", root.askedPath, "org.bluez.Adapter1", "Powered"]
    reader.running = true
  }

  function compare(answer) {
    var a = root.adapter
    if (!a || a.dbusPath !== root.askedPath) return
    var real = answer === "b true" ? true : answer === "b false" ? false : null
    if (real === null || real === a.enabled) {
      root.doubtPath = ""
      return
    }
    // The shell may only be a moment behind a change in progress: look again
    // before overruling it.
    if (root.doubtPath !== root.askedPath || root.doubtValue !== answer) {
      root.doubtPath = root.askedPath
      root.doubtValue = answer
      recheck.interval = 700
      recheck.restart()
      return
    }
    root.doubtPath = ""
    root.corrections += 1
    console.log("bluetooth-true-state: " + root.askedPath + " is " + (real ? "on" : "off") + ", the shell had " + (a.enabled ? "on" : "off") + (root.dryRun ? "; dry run, left as it is" : "; corrected"))
    if (!root.dryRun) a.enabled = real
  }

  onAdapterChanged: {
    root.doubtPath = ""
    check()
    // The power-on that gets missed lands within a second of the announcement.
    settle.restart()
  }
  Component.onCompleted: check()

  Connections {
    target: root.adapter
    function onEnabledChanged() { root.check() }
  }

  Timer {
    id: recheck
    interval: 700
    onTriggered: root.check()
  }

  Timer {
    id: settle
    interval: 2500
    onTriggered: root.check()
  }

  Process {
    id: reader
    stdout: StdioCollector {
      onStreamFinished: root.compare(text.trim())
    }
  }

  // Every change BlueZ reports for an adapter, heard on a subscription that
  // does not depend on the adapter being known yet.
  Process {
    id: monitor
    running: true
    command: ["gdbus", "monitor", "--system", "--dest", "org.bluez"]
    stdout: SplitParser {
      onRead: line => {
        if (line.indexOf("org.bluez.Adapter1") < 0 || line.indexOf("Powered") < 0) return
        recheck.interval = 300
        recheck.restart()
      }
    }
    onExited: restartMonitor.restart()
  }

  Timer {
    id: restartMonitor
    interval: 5000
    onTriggered: monitor.running = true
  }
}
