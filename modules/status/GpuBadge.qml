import QtQuick

// NVIDIA GPU usage % via nvidia-smi; "off" while the dGPU sleeps, "N/A" without nvidia-smi (see StatBadge).
StatBadge {
    kind: "gpu"
}
