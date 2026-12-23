function Test-IPInSubnet {
    <#
        .SYNOPSIS
            Use to determine if a given IP address, or a whole subnet, is within one or more subnets.

        .DESCRIPTION
            Returns $true if the given IP address is within any of the specified subnets, otherwise $false.
            The network and broadcast addresses of a subnet are considered to be within it.

            If -IP is itself a subnet in slash notation, returns $true only if all of it is within a single one
            of the specified subnets.

        .PARAMETER IP
            The IP address, or subnet in slash notation, to test.

        .PARAMETER Subnet
            One or more subnets to test against, in slash notation. The mask is required, it is not inferred
            from the address class.

        .EXAMPLE
            Test-IPInSubnet -IP 10.1.2.3 -Subnet 10.1.0.0/16

            Result
            ------
            True

        .EXAMPLE
            Test-IPInSubnet -IP 10.1.0.0/16 -Subnet 10.1.2.0/24

            Result
            ------
            False

        .EXAMPLE
            '10.1.2.3','8.8.8.8' | Test-IPInSubnet -Subnet 10.0.0.0/8,192.168.0.0/16

            Result
            ------
            True
            False
    #>
    param(
        [parameter(Mandatory, ValueFromPipeline, Position = 0)]
        [string]
        $IP,

        [parameter(Mandatory, Position = 1)]
        [string[]]
        $Subnet
    )
    begin {
        $InvalidSubnet = $false

        $Ranges = foreach ($Item in $Subnet) {
            # Checked here as Resolve-Subnet would infer a missing mask from the address class.
            if (-not $Item.Contains('/')) {
                Write-Error "'$Item' does not have a subnet mask. Specify -Subnet in slash notation, e.g. 10.0.0.0/8."
                $InvalidSubnet = $true
                continue
            }

            $Details = Resolve-Subnet -IP $Item
            if ($Details.Error) {
                Write-Error $Details.Error
                $InvalidSubnet = $true
                continue
            }

            [pscustomobject]@{
                Start = Convert-IPtoInt64 -ip $Details.NetworkAddr.IPAddressToString
                End   = Convert-IPtoInt64 -ip $Details.BroadcastAddr.IPAddressToString
            }
        }
    }
    process {

        # The error has already been reported. Don't return a result based on only some of the subnets.
        if ($InvalidSubnet) {
            return
        }

        # Non-terminating, so one invalid item in a pipeline doesn't stop the rest being processed.
        if ($IP.Contains('/')) {
            $Details = Resolve-Subnet -IP $IP
            if ($Details.Error) {
                Write-Error $Details.Error
                return
            }
            $Start = Convert-IPtoInt64 -ip $Details.NetworkAddr.IPAddressToString
            $End = Convert-IPtoInt64 -ip $Details.BroadcastAddr.IPAddressToString
        }
        else {
            if (-not (Test-IPv4Address -IP $IP)) {
                Write-Error "'$IP' is not a valid IPv4 address."
                return
            }
            $Start = $End = Convert-IPtoInt64 -ip $IP
        }

        foreach ($Range in $Ranges) {
            if ($Start -ge $Range.Start -and $End -le $Range.End) {
                return $true
            }
        }

        $false
    }
}
