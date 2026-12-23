function Join-Subnet {
    <#
        .SYNOPSIS
            Joins subnets into the fewest subnets that cover exactly the same addresses.

        .DESCRIPTION
            Combines adjacent subnets, and removes any that are duplicates of, or within, the others. Returns
            the resulting subnets in address order, as strings in slash notation, which can be piped to
            Get-Subnet or Get-SubnetHostAddress.

            The result never includes an address that wasn't in the subnets specified. This means it can be more
            than one subnet, and that some adjacent subnets can't be joined. For example 10.0.1.0/24 and
            10.0.2.0/24 are returned as they are, because no single subnet covers only those addresses: a /23
            has to start at an even number in the third octet, e.g. 10.0.0.0/23 or 10.0.2.0/23.

            An invalid subnet is reported as a non-terminating error, and the result is based on the remaining
            subnets. Use -ErrorAction Stop if an incomplete result would be a problem, e.g. for firewall rules.

        .PARAMETER Subnet
            The subnets to join, in slash notation and in any order. The mask is required, it is not inferred
            from the address class.

        .EXAMPLE
            Join-Subnet 10.0.0.0/24, 10.0.1.0/24

            Result
            ------
            10.0.0.0/23

        .EXAMPLE
            '10.0.0.0/24', '10.0.1.0/24', '10.0.2.0/24' | Join-Subnet

            Result
            ------
            10.0.0.0/23
            10.0.2.0/24

        .EXAMPLE
            Join-Subnet 10.0.0.0/8, 10.1.2.0/24, 192.168.0.0/16

            Result
            ------
            10.0.0.0/8
            192.168.0.0/16

            Description
            -----------
            10.1.2.0/24 is not returned because it is within 10.0.0.0/8.
    #>
    [CmdletBinding()]
    param(
        [parameter(Mandatory, ValueFromPipeline, Position = 0)]
        [string[]]
        $Subnet
    )
    begin {
        $Ranges = [System.Collections.Generic.List[object]]::new()
    }
    process {
        foreach ($Item in $Subnet) {

            # Invalid input is reported as a non-terminating error, so one bad item doesn't stop the rest
            # being processed.

            # Checked here as Resolve-Subnet would infer a missing mask from the address class.
            if (-not $Item.Contains('/')) {
                Write-Error "'$Item' does not have a subnet mask. Specify -Subnet in slash notation, e.g. 10.0.0.0/8."
                continue
            }

            $Details = Resolve-Subnet -IP $Item
            if ($Details.Error) {
                Write-Error $Details.Error
                continue
            }

            $Ranges.Add([pscustomobject]@{
                    Start = Convert-IPtoInt64 -ip $Details.NetworkAddr.IPAddressToString
                    End   = Convert-IPtoInt64 -ip $Details.BroadcastAddr.IPAddressToString
                })
        }
    }
    end {
        # Combine the ranges that overlap or are directly next to each other. As they're in order of their
        # start address, each one can only extend the last combined range or begin a new one.
        $Combined = [System.Collections.Generic.List[object]]::new()
        $Last = $null

        foreach ($Range in ($Ranges | Sort-Object -Property Start)) {
            if ($null -ne $Last -and $Range.Start -le $Last.End + 1) {
                $Last.End = [math]::Max($Last.End, $Range.End)
            }
            else {
                $Last = $Range
                $Combined.Add($Last)
            }
        }

        # Divide each combined range into the largest subnets that fit. A subnet has to start at a multiple of
        # its size, and can't go past the end of the range.
        foreach ($Range in $Combined) {
            $Start = $Range.Start

            while ($Start -le $Range.End) {
                $Mask = 32
                $Size = [int64]1

                while ($Mask -gt 0 -and $Start % ($Size * 2) -eq 0 -and $Start + ($Size * 2) - 1 -le $Range.End) {
                    $Size *= 2
                    $Mask--
                }

                "$(Convert-Int64toIP -int $Start)/$Mask"
                $Start += $Size
            }
        }
    }
}
