# putMeOnQuad9

**Encrypted DNS. Threat protection. Native Windows integration.**

![Platform](https://img.shields.io/badge/Platform-Windows%2011-0078D4?style=flat-square)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?style=flat-square)
![DNS](https://img.shields.io/badge/DNS-Quad9-E6257F?style=flat-square)
![Protocol](https://img.shields.io/badge/Protocol-DoH-238636?style=flat-square)
![Dependencies](https://img.shields.io/badge/Dependencies-None-238636?style=flat-square)

A lightweight, open-source PowerShell utility that automatically configures **Quad9 Secure + ECS with DNS over HTTPS (DoH)** on Windows.

No installers. No background services. No additional dependencies. No built-in telemetry.

[Official project website](https://cosmord.github.io/putMeOnQuad9/) · [Source code](https://github.com/cosmord/putMeOnQuad9/blob/main/install.ps1) · [Report an issue](https://github.com/cosmord/putMeOnQuad9/issues) · [Quad9](https://quad9.net/)

---

## Overview

putMeOnQuad9 simplifies the deployment of secure DNS on Windows by leveraging native operating system capabilities.

It automatically detects active physical network adapters, configures Quad9 Secure + ECS as the DNS provider, enables encrypted DNS resolution, disables plaintext DNS fallback and performs basic verification of the resulting configuration.

The project follows a minimalist approach: use existing operating system capabilities instead of introducing unnecessary software, services or complexity.

## Features

- Automatic detection of active physical network adapters.
- Native Windows DNS over HTTPS integration.
- Quad9 Secure + ECS configuration.
- IPv4 and IPv6 DNS support.
- DNSSEC validation through Quad9.
- DNS-level blocking of known malicious domains.
- Automatic DoH upgrade.
- Plaintext DNS fallback disabled.
- DNS cache flushing.
- Effective DNS protocol verification.
- DNSSEC validation testing.
- Administrator privilege validation.
- No third-party software dependencies.
- No persistent background processes.
- No built-in analytics or telemetry.
- Small, transparent and auditable source code.

## Installation

### Requirements

| Requirement | Specification |
|---|---|
| Operating system | Windows 11 with native DoH support |
| PowerShell | Windows PowerShell 5.1 or compatible environment |
| Privileges | Administrator |
| Internet connection | Required |
| Additional software | None |

### Tested environments

| Operating system | Build | Result |
|---|---|---|
| Windows 11 Enterprise | 26300 | Successful |
| Windows 11 IoT Enterprise LTSC 2024 | 26100 | Successful |

Other Windows editions may work if the required native networking and DoH cmdlets are available.

### Quick installation

Open **PowerShell as Administrator** and execute:

```powershell
irm https://raw.githubusercontent.com/cosmord/putMeOnQuad9/main/install.ps1 | iex
```

The script will automatically detect compatible network adapters, configure Quad9, enable encrypted DNS and verify the resulting configuration.

> **Security notice:** This command downloads and executes remote PowerShell code with administrative privileges. Always review the source code before executing it. The contents of the main branch may change over time.

### Manual installation

For users who prefer to inspect the script before execution, download it locally:

```powershell
Invoke-WebRequest -UseBasicParsing `
    -Uri "https://raw.githubusercontent.com/cosmord/putMeOnQuad9/main/install.ps1" `
    -OutFile ".\install.ps1"
```

Review its contents:

```powershell
Get-Content .\install.ps1
```

Then, from an elevated PowerShell session, execute:

```powershell
.\install.ps1
```

If Windows blocks the downloaded script because of its Internet origin, review it first and only unblock it if you trust its contents:

```powershell
Unblock-File -Path ".\install.ps1"
```

The utility does not require permanently disabling PowerShell execution policies.

## DNS configuration

putMeOnQuad9 uses the Quad9 Secure + ECS service.

| Configuration | Address |
|---|---|
| Primary IPv4 | `9.9.9.11` |
| Secondary IPv4 | `149.112.112.11` |
| Primary IPv6 | `2620:fe::11` |
| Secondary IPv6 | `2620:fe::fe:11` |
| DNS over HTTPS | `https://dns11.quad9.net/dns-query` |
| DNS over TLS hostname | `dns11.quad9.net` |

The script configures DoH, not DoT.

### DNS over HTTPS configuration

| Parameter | Value |
|---|---|
| AutoUpgrade | `True` |
| AllowFallbackToUdp | `False` |
| Threat filtering | Enabled |
| DNSSEC validation | Enabled by Quad9 |
| EDNS Client Subnet | Enabled |

Disabling plaintext DNS fallback may cause DNS resolution to fail if the encrypted resolver becomes unreachable. This is intentional and prevents the configured DoH servers from silently falling back to unencrypted DNS.

## How it works

The utility performs the following operations:

1. Validates administrator privileges.
2. Identifies the Windows version.
3. Detects active physical network adapters with a default gateway.
4. Displays the existing DNS configuration.
5. Checks native DoH compatibility.
6. Registers or updates Quad9 DoH templates.
7. Disables plaintext fallback for the configured servers.
8. Applies Quad9 DNS addresses.
9. Clears the Windows DNS cache.
10. Displays the resulting configuration.
11. Verifies the effective DNS protocol.
12. Performs a DNSSEC validation test.

Virtual network adapters are not intentionally modified.

### Architecture

```text
Applications and browsers
           |
           v
   Windows DNS Client
           |
           | DNS over HTTPS
           | Encrypted connection
           v
   Quad9 Secure + ECS
           |
           +-- DNSSEC validation
           +-- Threat intelligence
           +-- Malicious domain filtering
           |
           v
    DNS infrastructure
```

This architecture applies to applications that respect the Windows DNS client. Applications with independent DNS implementations may bypass it.

## Verification

### Verify Quad9 and encrypted DNS

```powershell
Clear-DnsClientCache
Resolve-DnsName -Type TXT proto.on.quad9.net.
```

Expected output:

```text
Name               Type TTL Section Strings
----               ---- --- ------- -------
proto.on.quad9.net TXT  60  Answer  {doh}
```

The `doh` response confirms that the tested DNS query reached Quad9 using DNS over HTTPS.

### Protocol reference

| Response | Meaning |
|---|---|
| `doh` | DNS over HTTPS |
| `dot` | DNS over TLS |
| `do53-udp` | Conventional unencrypted DNS over UDP |
| `do53-tcp` | Conventional unencrypted DNS over TCP |
| `dnscrypt-udp` | DNSCrypt over UDP |

### Inspect configured DNS servers

```powershell
Get-DnsClientServerAddress
```

### Inspect encryption settings

```powershell
Get-DnsClientDohServerAddress
```

Alternatively:

```powershell
netsh dnsclient show encryption
```

The configured Quad9 servers should have the following values:

```text
AllowFallbackToUdp : False
AutoUpgrade        : True
DohTemplate        : https://dns11.quad9.net/dns-query
```

### Verify DNSSEC validation

```powershell
Resolve-DnsName dnssec-failed.org -DnsOnly
```

A DNS server failure is the expected result when DNSSEC validation rejects this intentionally misconfigured domain.

A generic connectivity error or timeout alone does not demonstrate successful DNSSEC validation.

### Online verification

- [Quad9 Connection Test](https://on.quad9.net/)
- [DNS Leak Test](https://www.dnsleaktest.com/)
- [BrowserLeaks DNS Test](https://browserleaks.com/dns)

DNS leak testing services may identify Quad9 infrastructure by its hosting provider rather than the Quad9 name itself.

An unfamiliar infrastructure provider does not necessarily indicate a DNS leak.

## Browser configuration

Modern browsers may use their own encrypted DNS resolver independently of Windows.

To use the system-wide Quad9 configuration, disable the browser's independent DNS over HTTPS feature.

| Browser | Settings page |
|---|---|
| Firefox | `about:preferences#privacy` |
| Microsoft Edge | `edge://settings/privacy` |
| Google Chrome | `chrome://settings/security` |
| Brave | `brave://settings/security` |

Disabling browser-level DoH does not disable Windows-level DoH.

Alternatively, configure the browser to use Quad9 directly through its custom DNS provider settings:

```text
https://dns11.quad9.net/dns-query
```

VPN clients, proxies and applications with independent DNS implementations may override the system configuration.

## Security and privacy

Quad9 provides DNS-level protection against known malicious domains, including domains associated with:

- Malware distribution.
- Phishing campaigns.
- Botnet infrastructure.
- Command-and-control servers.
- Other known malicious infrastructure.

DNS over HTTPS encrypts DNS queries between the Windows DNS client and Quad9, reducing exposure to network-level interception and manipulation.

DNSSEC provides cryptographic authentication and integrity validation for signed DNS records.

However, DNS security is only one component of a defense-in-depth strategy.

### Security boundaries

| Capability | Supported |
|---|---|
| Encrypted DNS resolution | Yes |
| DNSSEC validation | Yes |
| Known malicious domain filtering | Yes |
| Plaintext fallback prevention for configured DoH servers | Yes |
| Antivirus protection | No |
| VPN functionality | No |
| Public IP anonymization | No |
| Full network traffic encryption | No |
| Guaranteed protection against unknown threats | No |
| Enforcement against independent DNS clients | No |

putMeOnQuad9 is not a replacement for antivirus software, a firewall, secure browsing practices or operating system security updates.

### Privacy policy

The utility does not implement:

- User tracking.
- Analytics.
- Telemetry.
- Advertising.
- Account registration.
- Personal data collection.
- Communication with a project-controlled backend.

The installation command retrieves the script from GitHub, and DNS resolution is subsequently handled by Quad9.

These external services operate under their respective privacy policies.

- [Quad9 Privacy Policy](https://quad9.net/privacy/policy/)
- [GitHub Privacy Statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement)

### About ECS

EDNS Client Subnet can improve geographic routing and content delivery network selection by sharing a truncated client network prefix with participating authoritative DNS infrastructure.

ECS does not provide additional malware protection.

Users who prioritize privacy over geographic optimization may prefer the standard Quad9 Secure service.

| Configuration | Quad9 Secure |
|---|---|
| Primary IPv4 | `9.9.9.9` |
| Secondary IPv4 | `149.112.112.112` |
| Primary IPv6 | `2620:fe::fe` |
| Secondary IPv6 | `2620:fe::9` |
| DNS over HTTPS | `https://dns.quad9.net/dns-query` |

These addresses are provided for reference. The current installer uses Secure + ECS by default.

## Restore automatic DNS configuration

To restore DNS servers automatically assigned by your network, open PowerShell as Administrator.

Identify your network adapter:

```powershell
Get-NetAdapter
```

### Wi-Fi

```powershell
Set-DnsClientServerAddress `
    -InterfaceAlias "Wi-Fi" `
    -ResetServerAddresses

Clear-DnsClientCache
```

### Ethernet

```powershell
Set-DnsClientServerAddress `
    -InterfaceAlias "Ethernet" `
    -ResetServerAddresses

Clear-DnsClientCache
```

Replace the interface alias if your adapter uses a different name.

This restores automatic DNS assignment. It does not necessarily restore previous manually configured DNS addresses or remove registered DoH templates.

## Troubleshooting

### Quad9 Connection Test displays NO

Check the effective DNS protocol:

```powershell
Resolve-DnsName -Type TXT proto.on.quad9.net.
```

If PowerShell returns `doh` but the Quad9 website displays `NO`, investigate whether your browser, VPN or proxy is using an independent DNS provider.

### Internet connectivity stops working

Some networks restrict external DNS providers or require their own DNS infrastructure.

Restore automatic DNS configuration using the instructions above.

### PowerShell reports missing DoH cmdlets

Verify whether the required command exists:

```powershell
Get-Command Add-DnsClientDohServerAddress `
    -ErrorAction SilentlyContinue
```

If the command is unavailable, your Windows installation may not support the native DoH configuration required by this utility.

### Verify HTTPS connectivity

```powershell
Test-NetConnection 9.9.9.11 -Port 443
Test-NetConnection 149.112.112.11 -Port 443
```

These commands test TCP connectivity to the configured resolvers. They do not independently confirm that DNS queries are encrypted.

## Known limitations

- Windows installations without compatible native DoH cmdlets are not supported.
- Corporate, educational and institutional networks may require internal DNS servers.
- Captive portals may require the network's original DNS configuration.
- VPN clients may override system DNS settings.
- Newly connected network adapters may require running the script again.
- Automatic configuration backup and rollback are not currently implemented.
- Browser-specific DNS settings must be configured separately.
- Successful DNS verification does not guarantee that every application uses Quad9.
- DNS filtering cannot detect every malicious domain.

## Project structure

```text
putMeOnQuad9/
├── .github/
│   └── workflows/
│       └── static.yml
├── install.ps1
├── putMeOnQuad9.html
├── README.md
└── LICENSE
```

| File | Purpose |
|---|---|
| `install.ps1` | DNS configuration and verification utility |
| `putMeOnQuad9.html` | Standalone project website |
| `static.yml` | GitHub Pages deployment workflow |
| `README.md` | Project documentation |
| `LICENSE` | Project licensing information |

The project website is static and does not require a dedicated backend.

## Project principles

**Minimalism. Transparency. Security. Privacy.**

putMeOnQuad9 is designed around the following principles:

- Prefer native operating system functionality.
- Keep the implementation small and auditable.
- Avoid unnecessary dependencies.
- Avoid persistent background processes.
- Do not introduce telemetry.
- Document security limitations honestly.
- Keep users in control of their systems.

## Roadmap

The following improvements are under consideration:

- [ ] Interactive Quad9 profile selection.
- [ ] Optional Secure mode without ECS.
- [ ] Configuration backup.
- [ ] Automatic rollback on configuration failure.
- [ ] Dedicated restoration script.
- [ ] Read-only diagnostic mode.
- [ ] Improved IPv4 and IPv6 connectivity diagnostics.
- [ ] Automated PowerShell testing with Pester.
- [ ] Versioned releases.
- [ ] Release integrity verification.
- [ ] Additional localization.

These are planned improvements, not currently implemented features.

## Contributing

Contributions, bug reports, security improvements and suggestions are welcome.

Please consider opening an issue before introducing major changes.

When reporting a problem, include:

- Windows edition and build.
- PowerShell version.
- Relevant error messages.
- Steps required to reproduce the issue.

Remove sensitive information, personal identifiers, public IP addresses and private network details before submitting diagnostic logs.

## Security disclosures

If you discover a security vulnerability, please use GitHub's private vulnerability reporting feature if available, or contact the maintainer privately.

Avoid publishing exploitable vulnerabilities or sensitive information in public issues.

## Resources

- [Quad9 Official Website](https://quad9.net/)
- [Quad9 Documentation](https://docs.quad9.net/)
- [Microsoft PowerShell Documentation](https://learn.microsoft.com/en-us/powershell/)
- [RFC 8484 — DNS Queries over HTTPS](https://www.rfc-editor.org/rfc/rfc8484)
- [RFC 4033 — DNS Security Introduction and Requirements](https://www.rfc-editor.org/rfc/rfc4033)
- [RFC 7871 — Client Subnet in DNS Queries](https://www.rfc-editor.org/rfc/rfc7871)

## Disclaimer

putMeOnQuad9 is an independent community project.

It is not affiliated with, endorsed by or officially maintained by the Quad9 Foundation or Microsoft.

Quad9 is a service operated by the Quad9 Foundation.

This utility modifies Windows network configuration. Review the source code and understand the implications before running it, especially on managed or institutional networks.

## License

See the [LICENSE](LICENSE) file for licensing information.

## Maintainer

**[cosmord](https://github.com/cosmord)**

---

**Less software. More security.**

Built for users who value privacy, transparency and control over their systems.
