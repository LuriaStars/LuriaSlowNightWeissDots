pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Optional: talks to a bulbd bridge (Tuya bulbs, JSON lines over a unix socket
// at $XDG_RUNTIME_DIR/bulbd.sock). Dormant when no bridge is running.
// bulbd serves one client at a time, so the socket is only held open while
// there's something to send, then dropped after a short idle so the
// other clients can still connect.
Singleton {
    id: root

    readonly property string socketPath: `${Quickshell.env("XDG_RUNTIME_DIR")}/bulbd.sock`
    readonly property bool connected: socket.connected
    property bool available
    property bool reachable: true // bulbd is up but the bulb itself may not answer

    property bool on
    property string mode: "white"
    property real brightness: 1 // 0-1
    property real colourtemp: 0 // 0 (warm) - 1 (cool)
    property real hue // 0-1
    property real saturation: 1 // 0-1

    property var outbox: []
    property var pending: null

    function refresh(): void {
        send({
            cmd: "state"
        });
    }

    function setOn(value: bool): void {
        on = value;
        send({
            cmd: value ? "on" : "off"
        });
    }

    function setBrightness(value: real): void {
        // tinytuya turns the bulb off for anything below its minimum level,
        // which left the power toggle saying "on" over a dark bulb; power is
        // the toggle's job, so the slider bottoms out at 1%
        brightness = Math.max(value, 0.01);
        if (mode === "colour")
            queueColour();
        else
            queue({
                cmd: "brightness",
                value: Math.round(brightness * 100)
            });
    }

    function setColourtemp(value: real): void {
        colourtemp = value;
        mode = "white";
        queue({
            cmd: "white",
            colourtemp: Math.round(value * 100),
            brightness: Math.round(brightness * 100)
        });
    }

    function setColour(h: real, s: real): void {
        hue = h;
        saturation = s;
        mode = "colour";
        queueColour();
    }

    function queueColour(): void {
        const c = Qt.hsva(hue, saturation, Math.max(brightness, 0.01), 1);
        queue({
            cmd: "colour",
            r: Math.round(c.r * 255),
            g: Math.round(c.g * 255),
            b: Math.round(c.b * 255)
        });
    }

    // Slider/picker drags: coalesce to the latest value and fire at a fixed
    // rate without waiting for ACKs, like bulbd expects for live control
    function queue(msg: var): void {
        msg.nowait = true;
        pending = msg;
        if (!throttle.running) {
            flushPending();
            throttle.start();
        }
    }

    function flushPending(): void {
        if (pending) {
            send(pending);
            pending = null;
        }
    }

    function send(msg: var): void {
        outbox = [...outbox, JSON.stringify(msg)];
        idle.restart();
        if (socket.connected)
            drain();
        else
            socket.connected = true;
    }

    function drain(): void {
        for (const line of outbox)
            socket.write(line + "\n");
        socket.flush();
        outbox = [];
    }

    function handleReply(line: string): void {
        let reply;
        try {
            reply = JSON.parse(line);
        } catch (e) {
            return;
        }
        available = true;
        if (!reply.ok) {
            // Failed commands mean the bulb isn't answering; the next state
            // refresh flips this back once it does
            reachable = false;
            console.warn("bulbd:", reply.error);
            return;
        }
        if (reply.reachable !== undefined)
            reachable = reply.reachable;
        if (reply.mode === undefined)
            return;

        on = reply.on;
        mode = reply.mode;
        brightness = reply.brightness / 100;
        colourtemp = reply.colourtemp / 100;
        if (reply.s > 0) {
            hue = reply.h / 360;
            saturation = reply.s / 100;
        }
        if (mode === "colour")
            brightness = reply.v / 100;
    }

    Socket {
        id: socket

        path: root.socketPath
        onConnectedChanged: {
            if (connected)
                root.drain();
        }
        onError: {
            root.available = false;
            root.outbox = [];
        }

        parser: SplitParser {
            onRead: data => root.handleReply(data)
        }
    }

    Timer {
        id: throttle

        interval: 100
        onTriggered: {
            if (root.pending) {
                root.flushPending();
                restart();
            }
        }
    }

    Timer {
        id: idle

        interval: 5000
        onTriggered: socket.connected = false
    }
}
