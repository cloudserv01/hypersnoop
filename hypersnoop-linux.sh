#!/bin/bash
# hypersnoop.sh - report whether this Linux machine looks virtualized. Read-only, no network, no changes.
re='VMware|VirtualBox|VBOX|QEMU|KVM|Xen|Hyper-V|Virtual Machine|Parallels|Bochs|innotek|Amazon EC2|Google Compute|OpenStack'
strong=0; weak=0
sig(){ printf '%-26s %-4s %s\n' "$1" "$2" "$3"; }
chk(){ # name, value, strong?
  if echo "$2" | grep -Eiq "$re"; then sig "$1" YES "$2"; [ "$3" = s ] && strong=$((strong+1)); else sig "$1" no "$2"; fi; }

dmi(){ cat /sys/class/dmi/id/$1 2>/dev/null; }
virt=$(systemd-detect-virt 2>/dev/null); [ -n "$virt" ] && [ "$virt" != none ] && { sig 'systemd-detect-virt' YES "$virt"; strong=$((strong+1)); } || sig 'systemd-detect-virt' no "${virt:-n/a}"
grep -qw hypervisor /proc/cpuinfo && { sig 'CPUID hypervisor flag' YES 'flag set'; weak=$((weak+1)); } || sig 'CPUID hypervisor flag' no ''
chk 'DMI product'   "$(dmi sys_vendor) / $(dmi product_name)" s
chk 'DMI BIOS'      "$(dmi bios_vendor) / $(dmi bios_version)" s
chk 'DMI board'     "$(dmi board_vendor) / $(dmi board_name)"
mac=$(cat /sys/class/net/*/address 2>/dev/null | grep -Ei '^(00:05:69|00:0c:29|00:1c:14|00:50:56|08:00:27|00:15:5d|52:54:00|00:16:3e)' | head -2 | tr '\n' ' ')
[ -n "$mac" ] && { sig 'NIC MAC prefix' YES "$mac"; strong=$((strong+1)); } || sig 'NIC MAC prefix' no ''
chk 'Disk model'    "$(lsblk -dno MODEL 2>/dev/null | tr '\n' ';')"
chk 'PCI devices'   "$(lspci 2>/dev/null | grep -Ei 'vmware|virtualbox|virtio|qemu|hyper-v' | head -2 | tr '\n' ';')"
lsmod 2>/dev/null | grep -Eq 'vmw_|vboxguest|virtio|hv_vmbus|xen_' && { sig 'Guest kernel modules' YES "$(lsmod | grep -Eo '^(vmw_[a-z_]+|vboxguest|virtio[a-z_]*|hv_vmbus|xen_[a-z]+)' | tr '\n' ' ')"; strong=$((strong+1)); } || sig 'Guest kernel modules' no ''
pgrep -x 'vmtoolsd|VBoxService|qemu-ga|hv_kvp_daemon' >/dev/null && { sig 'Guest agent process' YES 'running'; strong=$((strong+1)); } || sig 'Guest agent process' no ''
[ -f /proc/xen ] || [ -d /proc/xen ] && sig 'Xen /proc' YES ''
grep -qa container= /proc/1/environ 2>/dev/null || [ -f /.dockerenv ] && sig 'Container marker' YES '(container, not a full VM)'

echo
if [ $strong -ge 2 ]; then echo "VERDICT: VIRTUAL MACHINE (high confidence)"
elif [ $strong -eq 1 ]; then echo "VERDICT: LIKELY VIRTUAL MACHINE"
elif [ $weak -ge 1 ]; then echo "VERDICT: HYPERVISOR PRESENT, no VM identifiers (well-hidden guest or host with virtualization layer)"
else echo "VERDICT: PHYSICAL (no indicators)"; fi
