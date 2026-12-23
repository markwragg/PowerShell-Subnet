function Get-NetworkClass {
    <#
        .SYNOPSIS
            Use to determine the network class of a given IP address.

        .DESCRIPTION
            Returns A, B, C, D or E depending on the numeric value of the first octet of a given IP address.

        .PARAMETER IP
            The IP address to test.

        .EXAMPLE
            Get-NetworkClass -IP 172.16.1.2

            Result
            ------
            B

        .EXAMPLE
            '10.1.1.1' | Get-NetworkClass

            Result
            ------
            A
    #>
    param(
        [parameter(Mandatory,ValueFromPipeline)]
        [string]
        $IP
    )
    process {

        # Non-terminating, so one invalid item in a pipeline doesn't stop the rest being processed.
        if (-not (Test-IPv4Address -IP $IP)) {
            Write-Error "'$IP' is not a valid IPv4 address."
            return
        }

        $Octet = [int]$IP.Split('.')[0]

        if ($Octet -lt 128) { 'A' }
        elseif ($Octet -lt 192) { 'B' }
        elseif ($Octet -lt 224) { 'C' }
        elseif ($Octet -lt 240) { 'D' }
        else { 'E' }
    }
}
