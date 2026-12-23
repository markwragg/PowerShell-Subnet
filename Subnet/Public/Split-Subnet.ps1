function Split-Subnet {
    <#
        .SYNOPSIS
            Splits a subnet into smaller subnets of equal size.

        .DESCRIPTION
            Returns the subnets that a given subnet divides into, as strings in slash notation, which can be
            piped to Get-Subnet or Get-SubnetHostAddress. Specify either the mask of the new subnets, or how
            many to split the subnet into.

        .PARAMETER Subnet
            The subnet to split, in slash notation. The mask is required, it is not inferred from the address
            class.

        .PARAMETER NewMaskBits
            The numerical representation of the subnet mask of the new subnets. Can't be smaller than the mask
            of the subnet being split.

        .PARAMETER Count
            The number of subnets to split the subnet into. Must be a power of 2 (e.g. 2, 4, 8), as a subnet
            can't be divided equally into any other number of subnets.

        .EXAMPLE
            Split-Subnet 10.0.0.0/22 -NewMaskBits 24

            Result
            ------
            10.0.0.0/24
            10.0.1.0/24
            10.0.2.0/24
            10.0.3.0/24

        .EXAMPLE
            Split-Subnet 192.168.1.0/24 -Count 2

            Result
            ------
            192.168.1.0/25
            192.168.1.128/25

        .EXAMPLE
            Split-Subnet 10.0.0.0/22 -NewMaskBits 24 | Get-Subnet

            Description
            -----------
            Returns the subnet details for each of the new subnets.
    #>
    [CmdletBinding(DefaultParameterSetName = 'NewMaskBits')]
    param(
        [parameter(Mandatory, ValueFromPipeline, Position = 0)]
        [string]
        $Subnet,

        # Deliberately untyped: as [int], '' would be silently converted to 0. It's validated by
        # ConvertTo-PrefixLength instead.
        [parameter(Mandatory, Position = 1, ParameterSetName = 'NewMaskBits')]
        $NewMaskBits,

        [parameter(Mandatory, ParameterSetName = 'Count')]
        [int64]
        $Count
    )
    process {

        # Invalid input is reported as a non-terminating error, so one bad item in a pipeline doesn't stop
        # the rest being processed.

        # Checked here as Resolve-Subnet would infer a missing mask from the address class.
        if (-not $Subnet.Contains('/')) {
            Write-Error "'$Subnet' does not have a subnet mask. Specify -Subnet in slash notation, e.g. 10.0.0.0/8."
            return
        }

        $Details = Resolve-Subnet -IP $Subnet
        if ($Details.Error) {
            Write-Error $Details.Error
            return
        }

        if ($PSCmdlet.ParameterSetName -eq 'Count') {
            if ($Count -lt 1) {
                Write-Error "'$Count' is not a valid number of subnets. Specify a power of 2, e.g. 2, 4 or 8."
                return
            }

            if ($Count -gt ([int64]1 -shl (32 - $Details.Mask))) {
                Write-Error "'$Subnet' has too few addresses to be split into $Count subnets."
                return
            }

            # Each extra mask bit doubles the number of subnets, so this finds the first power of 2 that is at
            # least $Count. It can't be more than the number of addresses, as that's also a power of 2.
            $NewMask = $Details.Mask
            $PowerOf2 = [int64]1
            while ($PowerOf2 -lt $Count) {
                $PowerOf2 *= 2
                $NewMask++
            }

            if ($PowerOf2 -ne $Count) {
                Write-Error "'$Subnet' can't be split into $Count equal subnets. Specify a power of 2, e.g. $PowerOf2 to get at least $Count."
                return
            }
        }
        else {
            $NewMask = ConvertTo-PrefixLength -MaskBits $NewMaskBits
            if ($null -eq $NewMask) {
                Write-Error "'$NewMaskBits' is not a valid subnet mask. Specify a value between 0 and 32."
                return
            }

            if ($NewMask -lt $Details.Mask) {
                Write-Error "'$Subnet' can't be split into /$NewMask subnets, as they are larger than it."
                return
            }
        }

        if ($NewMask - $Details.Mask -gt 16) {
            Write-Warning "Splitting a /$($Details.Mask) subnet into /$NewMask subnets may take some time."
        }

        $Size = [int64]1 -shl (32 - $NewMask)
        $End = Convert-IPtoInt64 -ip $Details.BroadcastAddr.IPAddressToString

        # Inlined rather than calling Convert-Int64toIP, as this loop can run a very large number of times.
        for ($i = Convert-IPtoInt64 -ip $Details.NetworkAddr.IPAddressToString; $i -le $End; $i += $Size) {
            "$($i -shr 24 -band 255).$($i -shr 16 -band 255).$($i -shr 8 -band 255).$($i -band 255)/$NewMask"
        }
    }
}
