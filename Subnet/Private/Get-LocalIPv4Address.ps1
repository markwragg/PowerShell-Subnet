function Get-LocalIPv4Address {
    <#
        .SYNOPSIS
            Returns the IPv4 address and prefix length of the most suitable active, non-loopback network
            interface.

        .NOTES
            [System.Net.NetworkInformation.NetworkInterface] is part of the base class library, so unlike
            Get-NetIPAddress (Windows-only) this works the same way on Windows, Linux and macOS.

            Interfaces are returned in no useful order, so the first one may be a virtual switch (e.g.
            Hyper-V or WSL), or have only a self-assigned link-local (169.254.0.0/16) address. An address on
            an interface with an IPv4 gateway is preferred, then any other address, then a link-local one.
            The first address found wins a tie.

            -NetworkInterface exists so that the selection can be tested with stand-in objects.
    #>
    param (
        $NetworkInterface = [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()
    )

    $UnicastAddress = $null
    $BestRank = [int]::MaxValue

    foreach ($Interface in $NetworkInterface) {
        if ($Interface.OperationalStatus -ne 'Up' -or $Interface.NetworkInterfaceType -eq 'Loopback') {
            continue
        }

        $Properties = $Interface.GetIPProperties()

        # Some point-to-point interfaces (e.g. VPNs) report a gateway of 0.0.0.0, which isn't a real one.
        $Gateways = @($Properties.GatewayAddresses | Where-Object {
                $_.Address.AddressFamily -eq 'InterNetwork' -and $_.Address.IPAddressToString -ne '0.0.0.0'
            })

        foreach ($Candidate in $Properties.UnicastAddresses) {
            if ($Candidate.Address.AddressFamily -ne 'InterNetwork') {
                continue
            }

            $Rank = if ($Candidate.Address.IPAddressToString -like '169.254.*') { 2 }
            elseif ($Gateways.Count -eq 0) { 1 }
            else { 0 }

            if ($Rank -lt $BestRank) {
                $BestRank = $Rank
                $UnicastAddress = $Candidate
            }
        }
    }

    if (-not $UnicastAddress) {
        return
    }

    [pscustomobject]@{
        IPAddress    = $UnicastAddress.Address.IPAddressToString
        PrefixLength = Get-UnicastAddressPrefixLength -UnicastAddress $UnicastAddress
    }
}
