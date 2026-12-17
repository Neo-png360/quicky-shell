import QtQuick

// GPU usage % via AMD amdgpu sysfs or NVIDIA nvidia-smi; "off" while sleeping, "N/A" when unavailable.
StatBadge {
    kind: "gpu"
}
