#!/bin/bash
# hypersnoop-macos.sh - report whether this Mac looks virtualized. Read-only, no network, no changes.
re='VMware|VirtualBox|Parallels|QEMU|Virtual Mac|VirtualMac|Apple Virtualization|UTM|KVM'
strong=0; weak=0
sig(){ printf '%-26s %-4s %s\n' "$1" "$2" "$3"; }
chk(){ if echo "$2" | grep -Eiq "$re"; then sig "$1" YES "$2"; [ "$3" = s ] && strong=$((strong+1)); else sig "$1" no "$2"; fi; }

v=$(sysctl -n kern.hv_vmm_present 2>/dev/null)
[ "$v" = 1 ] && { sig 'kern.hv_vmm_present' YES 'hypervisor flag set'; weak=$((weak+1)); } || sig 'kern.hv_vmm_present' no "${v:-n/a}"
sysctl -n machdep.cpu.features 2>/dev/null | grep -qw VMM && { sig 'CPUID VMM bit (Intel)' YES 'set'; weak=$((weak+1)); } || sig 'CPUID VMM bit (Intel)' no ''
chk 'hw.model'        "$(sysctl -n hw.model 2>/dev/null)" s
chk 'Hardware profile' "$(system_profiler SPHardwareDataType 2>/dev/null | grep -Ei 'Model Name|Model Identifier|Boot ROM' | tr -s ' ' | tr '\n' ';')" s
chk 'IORegistry'      "$(ioreg -l 2>/dev/null | grep -Ei 'manufacturer|product-name' | grep -Ei "$re" | head -2 | tr -s ' ' | tr '\n' ';')"
chk 'Disk model'      "$(system_profiler SPStorageDataType SPNVMeDataType SPSerialATADataType 2>/dev/null | grep -Ei 'Device Name|Model' | tr -s ' ' | tr '\n' ';')"
mac=$(ifconfig 2>/dev/null | grep -Ei 'ether (00:05:69|00:0c:29|00:1c:14|00:50:56|08:00:27|00:1c:42|52:54:00)' | head -2 | tr -s ' ' | tr '\n' ' ')
[ -n "$mac" ] && { sig 'NIC MAC prefix' YES "$mac"; strong=$((strong+1)); } || sig 'NIC MAC prefix' no ''
pgrep -ix 'vmtoolsd|prl_tools|VBoxService' >/dev/null 2>&1 && { sig 'Guest tools process' YES 'running'; strong=$((strong+1)); } || sig 'Guest tools process' no ''
echo
if [ $strong -ge 2 ]; then echo "VERDICT: VIRTUAL MACHINE (high confidence)"
elif [ $strong -eq 1 ]; then echo "VERDICT: LIKELY VIRTUAL MACHINE"
elif [ $weak -ge 1 ]; then echo "VERDICT: HYPERVISOR PRESENT, no VM identifiers (note: Apple Silicon hosts can show this under some runtimes)"
else echo "VERDICT: PHYSICAL (no indicators)"; fi