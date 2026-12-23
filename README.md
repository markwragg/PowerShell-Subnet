# PowerShell-Subnet

[<img src="subnet-logo.png" align="right" width="100">](https://www.powershellgallery.com/packages/Subnet)

[![Build Status](https://github.com/markwragg/PowerShell-Subnet/actions/workflows/build.yml/badge.svg)](https://github.com/markwragg/PowerShell-Subnet/actions/workflows/build.yml)
![coverage](https://img.shields.io/badge/coverage-99%25-brightgreen.svg)
[![PowerShell Gallery Version](https://img.shields.io/powershellgallery/v/Subnet?label=PS%20Gallery)](https://www.powershellgallery.com/packages/Subnet)
[![PowerShell Gallery Downloads](https://img.shields.io/powershellgallery/dt/Subnet?color=D3D3D3)](https://www.powershellgallery.com/packages/Subnet)

A cross-platform PowerShell module for cmdlets related to network subnet calculations.

## Installation

The module is published in the PSGallery, so if you have PowerShell 5 or newer can be installed by running:

```powershell
Install-Module Subnet
```

Or:

```powershell
Install-PSResource Subnet
```

> [!NOTE]
> **Upgrading from 1.x:** Version 2.0 makes input validation stricter and changes some results. Check the following before upgrading:
>
> - **`Test-PublicIP` returns `$false` for more addresses.** It now only returns `$true` for globally reachable unicast addresses, so special-purpose ranges such as link-local (`169.254.0.0/16`), carrier-grade NAT (`100.64.0.0/10`), multicast (`224.0.0.0/4`) and the documentation ranges are no longer reported as public.
> - **Invalid input is a non-terminating error.** This applies to every cmdlet, so a `try`/`catch` around a cmdlet won't catch invalid input on its own. Add `-ErrorAction Stop` to make it terminating.
> - **IP addresses must be four plain decimal octets.** Zero-padded addresses (e.g. `192.168.001.001`), short forms (e.g. `10.1`) and addresses with surrounding whitespace are rejected.
>
> See the [CHANGELOG](https://github.com/markwragg/PowerShell-Subnet/blob/master/CHANGELOG.md) for the full list of changes.

## Cmdlets

| Cmdlet | Synopsis |
| ------ | -------- |
| [Get-NetworkClass](https://github.com/markwragg/PowerShell-Subnet/wiki/Get-NetworkClass) | Use to determine the network class of a given IP address. |
| [Get-Subnet](https://github.com/markwragg/PowerShell-Subnet/wiki/Get-Subnet) | Returns subnet details for the local IP address, or a given network address and mask. |
| [Get-SubnetHostAddress](https://github.com/markwragg/PowerShell-Subnet/wiki/Get-SubnetHostAddress) | Returns the list of usable host IP addresses, as `[ipaddress]` objects, for a given network address and mask. |
| [Join-Subnet](https://github.com/markwragg/PowerShell-Subnet/wiki/Join-Subnet) | Joins subnets into the fewest subnets that cover exactly the same addresses. |
| [Split-Subnet](https://github.com/markwragg/PowerShell-Subnet/wiki/Split-Subnet) | Splits a subnet into smaller subnets of equal size. |
| [Test-IPInSubnet](https://github.com/markwragg/PowerShell-Subnet/wiki/Test-IPInSubnet) | Use to determine if a given IP address, or a whole subnet, is within one or more subnets. |
| [Test-PrivateIP](https://github.com/markwragg/PowerShell-Subnet/wiki/Test-PrivateIP) | Use to determine if a given IP address is within the IPv4 private address space ranges. |
| [Test-PublicIP](https://github.com/markwragg/PowerShell-Subnet/wiki/Test-PublicIP) | Use to determine if a given IP address is within the IPv4 public address space. |

## Usage

Get the subnet details for a specified network address and mask using slash notation:

```powershell
Get-Subnet 192.168.4.56/24
```

Result:

```text
IPAddress        : 192.168.4.56
MaskBits         : 24
NetworkAddress   : 192.168.4.0
BroadcastAddress : 192.168.4.255
SubnetMask       : 255.255.255.0
NetworkClass     : C
Range            : 192.168.4.0 ~ 192.168.4.255
HostAddresses    : {192.168.4.1, 192.168.4.2, 192.168.4.3, 192.168.4.4...}
HostAddressCount : 254
```

Get the subnet details for a specified network address and mask, as specified via the `-MaskBits` parameter:

```powershell
Get-Subnet -IP 192.168.4.56 -MaskBits 20
```

Result:

```text
IPAddress        : 192.168.4.56
MaskBits         : 20
NetworkAddress   : 192.168.0.0
BroadcastAddress : 192.168.15.255
SubnetMask       : 255.255.240.0
NetworkClass     : C
Range            : 192.168.0.0 ~ 192.168.15.255
HostAddresses    : {192.168.0.1, 192.168.0.2, 192.168.0.3, 192.168.0.4...}
HostAddressCount : 4094
```

Get the subnet details for the current local network IP (works on Windows, Linux and macOS):

```powershell
Get-Subnet
```

Get just the list of host addresses for a subnet, without the rest of the subnet detail object. `Get-SubnetHostAddress` returns `[ipaddress]` objects by default; use `-AsString` for plain strings instead:

```powershell
Get-SubnetHostAddress 192.168.4.56/29 -AsString
```

Result:

```text
192.168.4.57
192.168.4.58
192.168.4.59
192.168.4.60
192.168.4.61
192.168.4.62
```

`Get-SubnetHostAddress` also accepts the object output by `Get-Subnet` via the pipeline:

```powershell
Get-Subnet 192.168.4.56/29 | Get-SubnetHostAddress
```

It also accepts objects with `IPAddress` and `PrefixLength` properties, such as those from `Get-NetIPAddress` (Windows only):

```powershell
Get-NetIPAddress -AddressFamily IPv4 -InterfaceAlias Ethernet | Get-SubnetHostAddress
```

Split a subnet into smaller ones, by specifying either their mask or how many you want (`-Count`, which must be a power of 2). The results can be piped to `Get-Subnet` or `Get-SubnetHostAddress`:

```powershell
Split-Subnet 10.0.0.0/22 -NewMaskBits 24
```

Result:

```text
10.0.0.0/24
10.0.1.0/24
10.0.2.0/24
10.0.3.0/24
```

Join subnets into the fewest that cover exactly the same addresses. Duplicates and overlapping subnets are removed. No extra addresses are ever included, so the result can be more than one subnet:

```powershell
Join-Subnet 10.0.0.0/24, 10.0.1.0/24, 10.0.2.0/24
```

Result:

```text
10.0.0.0/23
10.0.2.0/24
```

Test whether an IP address, or a whole subnet, is within one or more subnets:

```powershell
Test-IPInSubnet -IP 10.1.2.3 -Subnet 10.0.0.0/8, 192.168.0.0/16
```

Result:

```text
True
```

Test whether an IP address is within the private (RFC 1918) address space, or is a loopback (`127.0.0.0/8`) address:

```powershell
Test-PrivateIP -IP 172.16.1.2
```

Result:

```text
True
```

Or whether it's a public (globally reachable) address. An address that isn't private isn't necessarily public, e.g. link-local (`169.254.0.0/16`) or carrier-grade NAT (`100.64.0.0/10`) addresses are neither:

```powershell
Test-PublicIP -IP 8.8.8.8
```

Result:

```text
True
```

## Other Features

- `Get-Subnet`'s `HostAddressCount` is always calculated, regardless of subnet size, since it's just arithmetic. If the subnet size specified is larger than a /16, `Get-Subnet` will not return the full list of individual `HostAddresses` by default, and instead warn that this would take some time.
If you want to force the return of host addresses for these subnets, use `-Force`.
- `Get-SubnetHostAddress`, since returning host addresses is its only job, always calculates and returns them regardless of subnet size -- there's no `-Force` needed. It still warns if the subnet is larger than /16, since that may take some time.
- If no subnet mask size is specified, the cmdlets will use the default size for the class of address, and show a warning that they have done so.
