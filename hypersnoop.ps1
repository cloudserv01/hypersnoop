# hypersnoop.ps1 - report whether this Windows machine looks virtualized. Read-only, no network, no changes.
$s = @()   # signals
function Sig($name,$hit,$detail){ $script:s += [pscustomobject]@{Check=$name;Hit=[bool]$hit;Detail="$detail"} }

$cs  = Get-CimInstance Win32_ComputerSystem
$bios= Get-CimInstance Win32_BIOS
$bb  = Get-CimInstance Win32_BaseBoard
$vm  = 'VMware|VirtualBox|VBOX|QEMU|KVM|Xen|Hyper-V|Virtual Machine|Parallels|Bochs|innotek|Amazon EC2|Google Compute|OpenStack'

Sig 'Hypervisor bit (CPUID)'  $cs.HypervisorPresent  "HypervisorPresent=$($cs.HypervisorPresent) (also true on a host running Hyper-V/VBS)"
Sig 'Manufacturer/Model'      (("$($cs.Manufacturer) $($cs.Model)") -match $vm) "$($cs.Manufacturer) / $($cs.Model)"
Sig 'BIOS vendor/version'     (("$($bios.Manufacturer) $($bios.SMBIOSBIOSVersion) $($bios.Version)") -match $vm) "$($bios.Manufacturer) / $($bios.SMBIOSBIOSVersion)"
Sig 'Baseboard'               (("$($bb.Manufacturer) $($bb.Product)") -match $vm) "$($bb.Manufacturer) / $($bb.Product)"
$mac = (Get-CimInstance Win32_NetworkAdapterConfiguration | ? { $_.MACAddress -and $_.Description -notmatch "Host-Only|Virtual Ethernet Adapter|vEthernet|Hyper-V Virtual Ethernet|TAP|Tailscale|WireGuard" }).MACAddress
$macHit = $mac | ? { $_ -match '^(00:05:69|00:0C:29|00:1C:14|00:50:56|08:00:27|00:15:5D|52:54:00|00:16:3E)' }
Sig 'NIC MAC vendor prefix'   $macHit ($macHit -join ',')
$disk = (Get-CimInstance Win32_DiskDrive).Model -join '; '
Sig 'Disk model'              ($disk -match $vm) $disk
$gpu = (Get-CimInstance Win32_VideoController).Name -join '; '
Sig 'Video adapter'           ($gpu -match 'VMware|VirtualBox|Hyper-V|Microsoft Basic|QXL|Virtio|Parallels') $gpu
$dev = (Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | ? { $_.FriendlyName -match 'VMware SVGA|VMware Pointing|VMware Virtual disk|VMware PVSCSI|VMware VMXNET|VirtualBox Graphics|VirtualBox Guest|VirtIO|Virtio|QEMU|Hyper-V Video|Microsoft Hyper-V Video' }).FriendlyName | select -First 3
Sig 'Virtual PnP devices'     $dev ($dev -join '; ')
$svc = Get-Service -ErrorAction SilentlyContinue | ? { $_.Name -match '^(VMTools|VBoxService|QEMU-GA|xenbus)' }
Sig 'Guest agent service'     $svc (($svc.Name) -join ',')
Sig 'Cores / RAM'             ($cs.NumberOfLogicalProcessors -le 2 -and $cs.TotalPhysicalMemory -le 4GB) "$($cs.NumberOfLogicalProcessors) cpu / $([math]::Round($cs.TotalPhysicalMemory/1GB,1)) GB (weak signal)"
$temp = Get-CimInstance MSAcpi_ThermalZoneTemperature -Namespace root/wmi -ErrorAction SilentlyContinue
Sig 'No ACPI thermal zone'    (-not $temp) 'VMs usually expose none (weak signal)'

$strong = ($s | ? { $_.Hit -and $_.Check -notmatch 'Hypervisor bit|Cores|thermal' }).Count
$verdict = if($strong -ge 2){'VIRTUAL MACHINE (high confidence)'} elseif($strong -eq 1){'LIKELY VIRTUAL MACHINE'} elseif($cs.HypervisorPresent){'HYPERVISOR PRESENT but no VM identifiers (physical host with Hyper-V/VBS, or well-hidden guest)'} else {'PHYSICAL (no indicators)'}
$s | Format-Table -AutoSize -Wrap
"VERDICT: $verdict"
