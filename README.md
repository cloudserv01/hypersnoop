# HyperSnoop

Read-only scripts that report whether the machine they run on looks virtualized, in the spirit of `virt-what`. No network calls, no changes to the system. Run them only on machines you own or administer, or where the user has agreed.

| OS | Script |
|---|---|
| Windows (PowerShell 5.1 / 7) | `hypersnoop.ps1` |
| Linux | `hypersnoop-linux.sh` |
| macOS | `hypersnoop-macos.sh` |

## Run (fetch from GitHub, read first)

```powershell
irm https://raw.githubusercontent.com/cloudserv01/hypersnoop/main/hypersnoop.ps1 -OutFile hypersnoop.ps1; notepad hypersnoop.ps1; pwsh -File hypersnoop.ps1
```
```bash
curl -fsSLO https://raw.githubusercontent.com/cloudserv01/hypersnoop/main/hypersnoop-linux.sh && less hypersnoop-linux.sh && bash hypersnoop-linux.sh
curl -fsSLO https://raw.githubusercontent.com/cloudserv01/hypersnoop/main/hypersnoop-macos.sh && less hypersnoop-macos.sh && bash hypersnoop-macos.sh
```
Or use **Code > Download ZIP** / the Releases tab.

## How it decides

Strong signals: vendor/model, BIOS strings, NIC MAC prefixes, disk model, video adapter, guest-only devices, guest agent, guest kernel modules, `systemd-detect-virt`. Weak signals: CPUID hypervisor flag, low core/RAM, no thermal zone.

- 2+ strong hits: **VIRTUAL MACHINE**
- 1 strong hit: **LIKELY VIRTUAL MACHINE**
- Only the hypervisor flag: **HYPERVISOR PRESENT** (a physical host running Hyper-V/VBS also shows this)
- None: **PHYSICAL**

A guest tuned to hide these strings can evade detection. Treat the result as evidence, not proof.

## License
MIT