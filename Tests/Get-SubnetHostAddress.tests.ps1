Describe "Get-SubnetHostAddress PS$PSVersion" {

    BeforeAll {
        if (-not (Get-Module -Name 'Subnet')) {
            Import-Module $PSScriptRoot\..\Subnet
        }

        Mock Write-Warning {} -ModuleName Subnet
        Mock Write-Progress {} -ModuleName Subnet
    }

    It 'Should return just the host addresses for a subnet given via IP/Mask notation' {
        Get-SubnetHostAddress -IP 1.2.3.4/30 | Should -Be @('1.2.3.5', '1.2.3.6')
    }

    It 'Should return just the host addresses for a subnet given via -MaskBits' {
        Get-SubnetHostAddress -IP 1.2.3.4 -MaskBits 30 | Should -Be @('1.2.3.5', '1.2.3.6')
    }

    It 'Should accept pipeline input' {
        '1.2.3.4/30' | Get-SubnetHostAddress | Should -Be @('1.2.3.5', '1.2.3.6')
    }

    It 'Should return [ipaddress] objects rather than strings' {
        Get-SubnetHostAddress -IP 1.2.3.4/30 | ForEach-Object { $_ | Should -BeOfType [ipaddress] }
    }

    It 'Should return [ipaddress] objects for a /31 and a /32' {
        Get-SubnetHostAddress -IP 1.2.3.4/31 | ForEach-Object { $_ | Should -BeOfType [ipaddress] }
        Get-SubnetHostAddress -IP 1.2.3.4/32 | ForEach-Object { $_ | Should -BeOfType [ipaddress] }
    }

    It 'Should return strings instead of [ipaddress] objects when -AsString is used' {
        $Result = Get-SubnetHostAddress -IP 1.2.3.4/30 -AsString

        $Result | Should -Be @('1.2.3.5', '1.2.3.6')
        $Result | ForEach-Object { $_ | Should -BeOfType [string] }
    }

    It 'Should return strings for a /31 and a /32 when -AsString is used' {
        $Result31 = Get-SubnetHostAddress -IP 1.2.3.4/31 -AsString
        $Result31 | ForEach-Object { $_ | Should -BeOfType [string] }
        $Result31 | Should -Be @('1.2.3.4', '1.2.3.5')

        $Result32 = Get-SubnetHostAddress -IP 1.2.3.4/32 -AsString
        $Result32 | ForEach-Object { $_ | Should -BeOfType [string] }
        $Result32 | Should -Be '1.2.3.4'
    }

    It 'Should return the same host addresses as Get-Subnet for the same input' {
        $Expected = (Get-Subnet -IP 1.2.3.4/28).HostAddresses
        Get-SubnetHostAddress -IP 1.2.3.4/28 | Should -Be $Expected
    }

    It 'Should accept the output of Get-Subnet via the pipeline' {
        Get-Subnet -IP 1.2.3.4/30 | Get-SubnetHostAddress | Should -Be @('1.2.3.5', '1.2.3.6')
    }

    It 'Should throw a clear error for an invalid IP address instead of enumerating the entire IPv4 space' {
        { Get-SubnetHostAddress -IP 'blah' -ErrorAction Stop } | Should -Throw "*'blah' is not a valid IPv4 address*"
    }

    It 'Should throw rather than enumerate a network or fall back to the local subnet when -IP is null' {
        { Get-SubnetHostAddress -IP $null -ErrorAction Stop } | Should -Throw
    }

    It 'Should throw rather than enumerate a network or fall back to the local subnet when -IP is empty' {
        { Get-SubnetHostAddress -IP '' -ErrorAction Stop } | Should -Throw
    }

    It 'Should throw rather than enumerate a network or fall back to the local subnet when -IP is whitespace' {
        { Get-SubnetHostAddress -IP '  ' -ErrorAction Stop } | Should -Throw '*An IP address must be provided*'
    }

    It 'Should throw rather than enumerate a /0 network when -IP is a non-string value such as 0' {
        { Get-SubnetHostAddress -IP 0 -ErrorAction Stop } | Should -Throw "*'0' is not a valid IPv4 address*"
        { Get-SubnetHostAddress -IP 5 -MaskBits 30 -ErrorAction Stop } | Should -Throw "*'5' is not a valid IPv4 address*"
        { Get-SubnetHostAddress -IP @{ a = 1 } -ErrorAction Stop } | Should -Throw '*is not a valid IPv4 address*'
    }

    It 'Should infer the mask from the address class, rather than using /0, for a piped object without MaskBits' {
        $Result = [pscustomobject]@{ IPAddress = '192.168.1.4' } | Get-SubnetHostAddress
        $Result | Should -HaveCount 254
    }

    It 'Should use the PrefixLength of a piped object, such as from Get-NetIPAddress, as the mask' {
        [pscustomobject]@{ IPAddress = '10.1.2.3'; PrefixLength = [byte]30 } | Get-SubnetHostAddress -AsString | Should -Be @('10.1.2.1', '10.1.2.2')
    }

    It 'Should prefer -MaskBits, then a MaskBits property, over PrefixLength' {
        $Object = [pscustomobject]@{ IPAddress = '10.1.2.3'; MaskBits = 31; PrefixLength = 30 }
        $Object | Get-SubnetHostAddress -AsString | Should -Be @('10.1.2.2', '10.1.2.3')
        $Object | Get-SubnetHostAddress -MaskBits 32 -AsString | Should -Be '10.1.2.3'
    }

    It 'Should return consecutive addresses across a 256 address boundary' {
        $Strings = Get-SubnetHostAddress -IP 255.255.254.0/23 -AsString
        $Strings | Should -HaveCount 510
        $Strings[253..257] | Should -Be @('255.255.254.254', '255.255.254.255', '255.255.255.0', '255.255.255.1', '255.255.255.2')
        (Get-SubnetHostAddress -IP 255.255.254.0/23).IPAddressToString | Should -Be $Strings
    }

    It "Should throw for -MaskBits <Label> rather than treating it as /0" -ForEach @(
        @{ Label = '$null'; MaskBits = $null }
        @{ Label = "''"; MaskBits = '' }
        @{ Label = "' '"; MaskBits = ' ' }
        @{ Label = '33'; MaskBits = 33 }
    ) {
        { Get-SubnetHostAddress -IP 10.1.2.3 -MaskBits $MaskBits -ErrorAction Stop } | Should -Throw '*is not a valid subnet mask*'
    }

    It 'Should throw for an invalid MaskBits on a piped object' {
        { [pscustomobject]@{ IPAddress = '10.1.2.3'; MaskBits = 'abc' } | Get-SubnetHostAddress -ErrorAction Stop } | Should -Throw '*is not a valid subnet mask*'
    }

    It 'Should write a non-terminating error for invalid input and carry on with the rest of the pipeline' {
        $Result = '10.1.2.0/30', 'blah', '10.1.2.4/33', '10.1.2.4/30' | Get-SubnetHostAddress -AsString -ErrorAction SilentlyContinue -ErrorVariable Errors

        $Result | Should -Be @('10.1.2.1', '10.1.2.2', '10.1.2.5', '10.1.2.6')
        $Errors | Should -HaveCount 2
        $Errors[0].Exception.Message | Should -BeLike "*'blah' is not a valid IPv4 address*"
        $Errors[1].Exception.Message | Should -BeLike "*'10.1.2.4/33' does not have a valid subnet mask*"
    }

    It 'Should throw when -MaskBits conflicts with the mask in -IP' {
        { Get-SubnetHostAddress -IP 10.0.0.0/24 -MaskBits 30 -ErrorAction Stop } | Should -Throw '*conflicts with the specified subnet mask of 30*'
    }

    It 'Should accept an [ipaddress] object as -IP' {
        Get-SubnetHostAddress -IP ([ipaddress]'1.2.3.4') -MaskBits 30 -AsString | Should -Be @('1.2.3.5', '1.2.3.6')
        [ipaddress]'1.2.3.4' | Get-SubnetHostAddress -MaskBits 30 -AsString | Should -Be @('1.2.3.5', '1.2.3.6')
    }

    It 'Should reject an IPv6 [ipaddress] object' {
        { Get-SubnetHostAddress -IP ([ipaddress]'::1') -MaskBits 30 -ErrorAction Stop } | Should -Throw "*'::1' is not a valid IPv4 address*"
    }

    It 'Should always calculate and return host addresses, even for a subnet larger than /16' {

        $Result = Get-SubnetHostAddress -IP 10.0.0.0 -MaskBits 14

        $Result | Should -HaveCount 262142
        $Result[0] | Should -Be '10.0.0.1'
        $Result[-1] | Should -Be '10.3.255.254'
    }

    It 'Should warn when the subnet is larger than /16' {

        Get-SubnetHostAddress -IP 10.0.0.0 -MaskBits 14 | Out-Null

        Should -Invoke Write-Warning -ModuleName Subnet -Times 1 -Exactly
    }

    It 'Should not warn when the subnet is /16 or smaller' {

        Get-SubnetHostAddress -IP 1.2.3.4/24 | Out-Null

        Should -Invoke Write-Warning -ModuleName Subnet -Times 0 -Exactly
    }
}
