pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// CPU / RAM usage from /proc (FileView), NVIDIA GPU from `nvidia-smi`.
// Polls only while something uses it: badges/menus call acquire(kind) / release(kind).
// The GPU is NOT queried while the nvidia driver has it runtime-suspended (hybrid laptops):
// nvidia-smi would wake the dGPU and drain the battery; it then reports `gpuSleeping`.
Singleton {
    id: root

    readonly property real cpu: _cpu                                  // 0..100
    readonly property int cpuThreads: _threads
    readonly property real ram: _memTotal > 0 ? (_memTotal - _memAvail) / _memTotal * 100 : 0
    readonly property real ramUsedGiB: (_memTotal - _memAvail) / 1048576
    readonly property real ramTotalGiB: _memTotal / 1048576
    readonly property bool gpuAvailable: !_gpuMissing                  // nvidia-smi could be started
    readonly property bool gpuSleeping: _gpuSleeping
    readonly property real gpu: _gpuSleeping ? 0 : (_gpu.util ?? 0)
    readonly property int gpuMemUsedMiB: _gpu.memUsed ?? 0
    readonly property int gpuMemTotalMiB: _gpu.memTotal ?? 0
    readonly property int gpuTemp: _gpu.temp ?? 0
    readonly property string gpuName: _gpu.name ?? ""
    readonly property int interval: Math.max(1000, Math.min(10000, ConfigService.options.statsInterval))

    property real _cpu: 0
    property int _threads: 0
    property var _prevCpu: null                 // { total, idle } from the previous sample
    property real _memTotal: 0                  // kB
    property real _memAvail: 0                  // kB
    property var _gpu: ({})
    property bool _gpuMissing: false
    property bool _gpuSleeping: false
    property int _cpuUsers: 0
    property int _ramUsers: 0
    property int _gpuUsers: 0

    // kind: "cpu" | "ram" | "gpu" | "all"
    function acquire(kind) {
        root._count(kind, 1);
        root._tick();
    }
    function release(kind) {
        root._count(kind, -1);
    }

    function _count(kind, d) {
        if (kind === "cpu" || kind === "all")
            root._cpuUsers = Math.max(0, root._cpuUsers + d);
        if (kind === "ram" || kind === "all")
            root._ramUsers = Math.max(0, root._ramUsers + d);
        if (kind === "gpu" || kind === "all")
            root._gpuUsers = Math.max(0, root._gpuUsers + d);
    }

    function _tick() {
        if (root._cpuUsers > 0)
            statFile.reload();
        if (root._ramUsers > 0)
            memFile.reload();
        if (root._gpuUsers > 0 && !root._gpuMissing && !pmProc.running && !gpuProc.running)
            pmProc.running = true;
    }

    // First line: "cpu  user nice system idle iowait irq softirq steal …" (jiffies since boot).
    function _parseStat(text) {
        const s = String(text ?? "");
        const nl = s.indexOf("\n");
        const first = nl >= 0 ? s.slice(0, nl) : s;
        if (root._threads === 0)
            root._threads = (s.match(/^cpu\d+\s/gm) ?? []).length;
        const f = first.trim().split(/\s+/).slice(1, 9).map(Number);
        if (f.length < 5 || f.some(isNaN))
            return;
        const total = f.reduce((a, b) => a + b, 0);
        const idle = f[3] + f[4];
        const p = root._prevCpu;
        if (p && total > p.total)
            root._cpu = Math.max(0, Math.min(100, (1 - (idle - p.idle) / (total - p.total)) * 100));
        root._prevCpu = { total: total, idle: idle };
    }

    function _parseMem(text) {
        const s = String(text ?? "");
        root._memTotal = Number((/^MemTotal:\s+(\d+)/m.exec(s) ?? [0, 0])[1]);
        root._memAvail = Number((/^MemAvailable:\s+(\d+)/m.exec(s) ?? [0, 0])[1]);
    }

    // runtime_status of every device bound to the nvidia driver ("active", "suspended", …).
    // No output (no runtime PM / desktop GPU) → just query nvidia-smi.
    function _onPm(text) {
        const s = String(text ?? "");
        root._gpuSleeping = s.indexOf("suspended") >= 0 && s.indexOf("active") < 0;
        if (!root._gpuSleeping)
            gpuProc.running = true;
    }

    // "45, 1234, 6144, 52, NVIDIA GeForce RTX 3060 Laptop GPU" — first GPU only.
    function _parseGpu(text) {
        const line = String(text ?? "").split("\n").find(l => l.trim() !== "") ?? "";
        const f = line.split(",").map(x => x.trim());
        if (f.length < 5)
            return;
        const n = v => isNaN(Number(v)) ? 0 : Number(v);              // "[N/A]" → 0
        root._gpu = { util: n(f[0]), memUsed: n(f[1]), memTotal: n(f[2]), temp: n(f[3]),
                      name: f.slice(4).join(",") };
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: root._parseStat(statFile.text())
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: root._parseMem(memFile.text())
    }

    Process {
        id: pmProc
        command: ["sh", "-c", "cat /sys/bus/pci/drivers/nvidia/*/power/runtime_status 2>/dev/null; true"]
        stdout: StdioCollector { onStreamFinished: root._onPm(this.text) }
    }

    Process {
        id: gpuProc
        property bool began: false
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,name",
                  "--format=csv,noheader,nounits"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root._parseGpu(this.text) }
        onStarted: gpuProc.began = true
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && !root._gpu.name) {
                root._gpuMissing = true;
                console.warn("[SystemStatsService] nvidia-smi exited with code", exitCode, "— stopping GPU polling");
            }
        }
        onRunningChanged: {
            if (gpuProc.running)
                return;
            if (!gpuProc.began) {
                root._gpuMissing = true;
                console.warn("[SystemStatsService] nvidia-smi not found; GPU usage shows N/A");
            }
            gpuProc.began = false;
        }
    }

    Timer {
        interval: root.interval
        repeat: true
        running: root._cpuUsers + root._ramUsers + root._gpuUsers > 0
        onTriggered: root._tick()
    }
}
