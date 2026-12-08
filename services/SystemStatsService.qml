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
    readonly property real gpu: _gpuSleeping ? 0 : _gpuUtil
    readonly property int gpuMemUsedMiB: _gpuMemUsed
    readonly property int gpuMemTotalMiB: _gpuMemTotal
    readonly property int gpuTemp: _gpuTemp
    readonly property string gpuName: _gpuName
    readonly property int interval: Math.max(1000, Math.min(10000, ConfigService.options.statsInterval))

    property real _cpu: 0
    property int _threads: 0
    property real _prevTotal: 0                 // jiffies from the previous sample
    property real _prevIdle: 0
    property real _memTotal: 0                  // kB
    property real _memAvail: 0                  // kB
    property real _gpuUtil: 0
    property int _gpuMemUsed: 0
    property int _gpuMemTotal: 0
    property int _gpuTemp: 0
    property string _gpuName: ""
    property bool _gpuMissing: false
    property bool _gpuSleeping: false
    property int _cpuUsers: 0
    property int _ramUsers: 0
    property int _gpuUsers: 0

    // kind: "cpu" | "ram" | "gpu" | "all"
    function acquire(kind) {
        root._count(kind, 1);
        root._tick(kind);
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

    function _tick(kind) {
        const all = !kind || kind === "all";
        if (root._cpuUsers > 0 && (all || kind === "cpu"))
            statFile.reload();
        if (root._ramUsers > 0 && (all || kind === "ram"))
            memFile.reload();
        if (root._gpuUsers > 0 && (all || kind === "gpu") && !root._gpuMissing && !gpuProc.running)
            gpuProc.running = true;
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
        if (root._prevTotal > 0 && total > root._prevTotal)
            root._cpu = Math.max(0, Math.min(100, (1 - (idle - root._prevIdle) / (total - root._prevTotal)) * 100));
        root._prevTotal = total;
        root._prevIdle = idle;
    }

    function _parseMem(text) {
        const s = String(text ?? "");
        root._memTotal = Number((/^MemTotal:\s+(\d+)/m.exec(s) ?? [0, 0])[1]);
        root._memAvail = Number((/^MemAvailable:\s+(\d+)/m.exec(s) ?? [0, 0])[1]);
    }

    // "SUSPENDED" when runtime-suspended, "MISSING" when nvidia-smi absent, else CSV line:
    // "45, 1234, 6144, 52, NVIDIA GeForce RTX 3060 Laptop GPU"
    function _parseGpu(text) {
        const line = String(text ?? "").split("\n").map(l => l.trim()).find(l => l !== "") ?? "";
        if (line === "SUSPENDED") {
            root._gpuSleeping = true;
            return;
        }
        if (line === "MISSING") {
            root._gpuMissing = true;
            return;
        }
        root._gpuSleeping = false;
        const f = line.split(",").map(x => x.trim());
        if (f.length < 5)
            return;
        const n = v => isNaN(Number(v)) ? 0 : Number(v);              // "[N/A]" → 0
        root._gpuUtil = n(f[0]);
        root._gpuMemUsed = n(f[1]);
        root._gpuMemTotal = n(f[2]);
        root._gpuTemp = n(f[3]);
        root._gpuName = f.slice(4).join(",");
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

    // Single process: checks NVIDIA runtime PM with shell `read` (no `cat` fork) before exec'ing
    // nvidia-smi, halving process forks while still never waking a suspended dGPU.
    Process {
        id: gpuProc
        command: ["sh", "-c",
            "susp=0; act=0; " +
            "for f in /sys/bus/pci/drivers/nvidia/*/power/runtime_status; do " +
            "[ -r \"$f\" ] || continue; read -r s < \"$f\" 2>/dev/null || continue; " +
            "[ \"$s\" = suspended ] && susp=1; [ \"$s\" = active ] && act=1; done; " +
            "[ \"$susp\" = 1 ] && [ \"$act\" = 0 ] && { echo SUSPENDED; exit 0; }; " +
            "command -v nvidia-smi >/dev/null 2>&1 || { echo MISSING; exit 0; }; " +
            "exec nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,name --format=csv,noheader,nounits"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root._parseGpu(this.text) }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && root._gpuName === "")
                root._gpuMissing = true;
        }
    }

    Timer {
        interval: root.interval
        repeat: true
        running: root._cpuUsers > 0 || root._ramUsers > 0 || (root._gpuUsers > 0 && !root._gpuMissing)
        onTriggered: root._tick()
    }
}
