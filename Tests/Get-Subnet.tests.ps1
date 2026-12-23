Describe "Get-Subnet PS$PSVersion" {

    BeforeAll {
        if (-not (Get-Module -Name 'Subnet')) {
            Import-Module $PSScriptRoot\..\Subnet
        }

        Mock Write-Warning {} -ModuleName Subnet
        Mock Write-Progress {} -ModuleName Subnet
    }

    It 'Should calculate a Subnet IP with mask' {

        $Result = Get-Subnet -IP 1.2.3.4/24

        $Result | Should -BeOfType [pscustomobject]
        $Result.IPAddress | Should -Be '1.2.3.4'
        $Result.MaskBits | Should -Be 24
        $Result.NetworkAddress | Should -Be '1.2.3.0'
        $Result.BroadcastAddress | Should -Be '1.2.3.255'
        $Result.NetworkClass | Should -Be 'A'
        $Result.Range | Should -Be '1.2.3.0 ~ 1.2.3.255'
        $Result.HostAddresses | Should -HaveCount 254
        $Result.HostAddresses | ForEach-Object { $_ | Should -BeOfType [string] }
    }

    It 'Should calculate a Subnet IP with mask declared separately' {

        $Result = Get-Subnet -IP 1.2.3.4 -Mask 24

        $Result | Should -BeOfType [pscustomobject]
        $Result.IPAddress | Should -Be '1.2.3.4'
        $Result.MaskBits | Should -Be 24
        $Result.NetworkAddress | Should -Be '1.2.3.0'
        $Result.BroadcastAddress | Should -Be '1.2.3.255'
        $Result.NetworkClass | Should -Be 'A'
        $Result.Range | Should -Be '1.2.3.0 ~ 1.2.3.255'
        $Result.HostAddresses | Should -HaveCount 254
    }

    It 'Should throw a clear error for an invalid IP address instead of returning a bogus subnet' {
        { Get-Subnet -IP 'blah' -ErrorAction Stop } | Should -Throw "*'blah' is not a valid IPv4 address*"
    }

    It 'Should calculate a Subnet IP for a /31' {

        $Result = Get-Subnet -IP 1.2.3.4/31

        $Result | Should -BeOfType [pscustomobject]
        $Result.IPAddress | Should -Be '1.2.3.4'
        $Result.MaskBits | Should -Be 31
        $Result.NetworkAddress | Should -Be $null
        $Result.BroadcastAddress | Should -Be $null
        $Result.NetworkClass | Should -Be 'A'
        $Result.Range | Should -Be '1.2.3.4 ~ 1.2.3.5'
        $Result.HostAddresses | Should -HaveCount 2
    }

    It 'Should calculate a Subnet IP for a /32' {

        $Result = Get-Subnet -IP 1.2.3.4/32

        $Result | Should -BeOfType [pscustomobject]
        $Result.IPAddress | Should -Be '1.2.3.4'
        $Result.MaskBits | Should -Be 32
        $Result.NetworkAddress | Should -Be $null
        $Result.BroadcastAddress | Should -Be $null
        $Result.NetworkClass | Should -Be 'A'
        $Result.Range | Should -Be '1.2.3.4 ~ 1.2.3.4'
        $Result.HostAddresses | Should -HaveCount 1
    }

    It 'Should calculate the Subnet of the local NIC IP' {

        $Result = Get-Subnet

        $Result | Should -BeOfType [pscustomobject]
        $Result.IPAddress | Should -Not -Be $null
        $Result.MaskBits | Should -Not -Be $null
        $Result.NetworkAddress | Should -Not -Be $null
        $Result.BroadcastAddress | Should -Not -Be $null
        $Result.NetworkClass | Should -Not -Be $null
        $Result.Range | Should -Not -Be $null
    }

    It 'Should calculate the Subnet of the local NIC IP when mocked' {

        Mock Get-LocalIPv4Address {
            [pscustomobject]@{
                IPAddress    = '192.168.1.50'
                PrefixLength = 24
            }
        } -ModuleName Subnet

        $Result = Get-Subnet

        $Result | Should -BeOfType [pscustomobject]
        $Result.IPAddress | Should -Be '192.168.1.50'
        $Result.MaskBits | Should -Be 24
        $Result.NetworkAddress | Should -Be '192.168.1.0'
        $Result.BroadcastAddress | Should -Be '192.168.1.255'
    }

    It 'Should throw a clear error when no local IPv4 address can be found' {

        Mock Get-LocalIPv4Address { $null } -ModuleName Subnet

        { Get-Subnet -ErrorAction Stop } | Should -Throw '*Please specify the -IP parameter explicitly*'
    }

    Context 'HostAddressCount is always calculated, even when the address list is not' {

        It 'Should calculate HostAddressCount for a /8 without enumerating host addresses' {

            $Result = Get-Subnet -IP 10.0.0.0 -MaskBits 8

            $Result.HostAddresses | Should -BeNullOrEmpty
            $Result.HostAddressCount | Should -Be 16777214
        }

        It 'Should calculate HostAddressCount for a /0' {

            $Result = Get-Subnet -IP 0.0.0.0 -MaskBits 0

            $Result.HostAddresses | Should -BeNullOrEmpty
            $Result.HostAddressCount | Should -Be 4294967294
        }
    }

    Context 'CIDR to Subnet conversions' {
        $TestCases = @(
            @{'CIDR' = 0; 'Subnet' = '0.0.0.0' }
            @{'CIDR' = 1; 'Subnet' = '128.0.0.0' }
            @{'CIDR' = 2; 'Subnet' = '192.0.0.0' }
            @{'CIDR' = 3; 'Subnet' = '224.0.0.0' }
            @{'CIDR' = 4; 'Subnet' = '240.0.0.0' }
            @{'CIDR' = 5; 'Subnet' = '248.0.0.0' }
            @{'CIDR' = 6; 'Subnet' = '252.0.0.0' }
            @{'CIDR' = 7; 'Subnet' = '254.0.0.0' }
            @{'CIDR' = 8; 'Subnet' = '255.0.0.0' }
            @{'CIDR' = 9; 'Subnet' = '255.128.0.0' }
            @{'CIDR' = 10; 'Subnet' = '255.192.0.0' }
            @{'CIDR' = 11; 'Subnet' = '255.224.0.0' }
            @{'CIDR' = 12; 'Subnet' = '255.240.0.0' }
            @{'CIDR' = 13; 'Subnet' = '255.248.0.0' }
            @{'CIDR' = 14; 'Subnet' = '255.252.0.0' }
            @{'CIDR' = 15; 'Subnet' = '255.254.0.0' }
            @{'CIDR' = 16; 'Subnet' = '255.255.0.0' }
            @{'CIDR' = 17; 'Subnet' = '255.255.128.0' }
            @{'CIDR' = 18; 'Subnet' = '255.255.192.0' }
            @{'CIDR' = 19; 'Subnet' = '255.255.224.0' }
            @{'CIDR' = 20; 'Subnet' = '255.255.240.0' }
            @{'CIDR' = 21; 'Subnet' = '255.255.248.0' }
            @{'CIDR' = 22; 'Subnet' = '255.255.252.0' }
            @{'CIDR' = 23; 'Subnet' = '255.255.254.0' }
            @{'CIDR' = 24; 'Subnet' = '255.255.255.0' }
            @{'CIDR' = 25; 'Subnet' = '255.255.255.128' }
            @{'CIDR' = 26; 'Subnet' = '255.255.255.192' }
            @{'CIDR' = 27; 'Subnet' = '255.255.255.224' }
            @{'CIDR' = 28; 'Subnet' = '255.255.255.240' }
            @{'CIDR' = 29; 'Subnet' = '255.255.255.248' }
            @{'CIDR' = 30; 'Subnet' = '255.255.255.252' }
            @{'CIDR' = 31; 'Subnet' = '255.255.255.254' }
            @{'CIDR' = 32; 'Subnet' = '255.255.255.255' }
        )

        It "Should convert /<CIDR> to <Subnet>" -TestCases $TestCases {
            (Get-Subnet -IP 10.1.2.3 -MaskBits $CIDR).SubnetMask | Should -BeExactly $Subnet
        }
    }

    Context 'Network class identification' {
        $TestCases = @(
            @{'IP' = '0.1.2.3'; 'Class' = 'A'; 'SubnetMask' = '255.0.0.0' }
            @{'IP' = '128.1.2.3'; 'Class' = 'B'; 'SubnetMask' = '255.255.0.0' }
            @{'IP' = '192.1.2.3'; 'Class' = 'C'; 'SubnetMask' = '255.255.255.0' }
        )

        It "Should identify <IP> as <Class> with Mask <SubnetMask>" -TestCases $TestCases {
            param($IP, $Class, $SubnetMask)

            $Result = (Get-Subnet -IP $IP)

            $Result.NetworkClass | Should -Be $Class
            $Result.SubnetMask | Should -Be $SubnetMask
        }

        $TestCases = @(
            @{'IP' = '224.1.2.3'; 'Class' = 'D' }
            @{'IP' = '240.1.2.3'; 'Class' = 'E' }
        )

        It "Should identify <IP> as <Class>" -TestCases $TestCases {
            param($IP, $Class)

            $Result = (Get-Subnet -IP $IP -MaskBits 24)

            $Result.NetworkClass | Should -Be $Class
        }
    }

    Context 'Invalid IP' {

        It "Should throw for an invalid IP" {
            { Get-Subnet -IP 300.1.2.3 -ErrorAction Stop } | Should -Throw
        }

        It 'Should write a non-terminating error for invalid input and carry on with the rest of the pipeline' {
            $Result = '10.1.2.3/30', 'blah', '10.1.2.3/33', '192.168.1.1/30' | Get-Subnet -ErrorAction SilentlyContinue -ErrorVariable Errors

            $Result.NetworkAddress.IPAddressToString | Should -Be @('10.1.2.0', '192.168.1.0')
            $Errors | Should -HaveCount 2
            $Errors[0].Exception.Message | Should -BeLike "*'blah' is not a valid IPv4 address*"
            $Errors[1].Exception.Message | Should -BeLike "*'10.1.2.3/33' does not have a valid subnet mask*"
        }
    }

    Context 'Host addresses from elsewhere' {

        It 'Should not return the host addresses of the previous pipeline item when the list is skipped' {
            $Result = '192.168.1.0/30', '10.0.0.0/8' | Get-Subnet

            $Result[0].HostAddresses | Should -Be @('192.168.1.1', '192.168.1.2')
            $Result[1].HostAddresses | Should -BeNullOrEmpty
            $Result[1].HostAddressCount | Should -Be 16777214
        }

        It 'Should not return the value of a global $HostAddresses variable when the list is skipped' {
            $Previous = Get-Variable -Name HostAddresses -Scope Global -ErrorAction SilentlyContinue
            $global:HostAddresses = 'bogus'
            try {
                (Get-Subnet -IP 10.0.0.0/8).HostAddresses | Should -BeNullOrEmpty
            }
            finally {
                if ($Previous) { $global:HostAddresses = $Previous.Value }
                else { Remove-Variable -Name HostAddresses -Scope Global }
            }
        }
    }

    Context 'Empty -IP' {

        It 'Should throw for -IP <Label> rather than using the local subnet' -ForEach @(
            @{ Label = '$null'; IP = $null }
            @{ Label = "''"; IP = '' }
            @{ Label = "' '"; IP = ' ' }
        ) {
            { Get-Subnet -IP $IP -ErrorAction Stop } | Should -Throw '*An IP address must be provided*'
            { $IP | Get-Subnet -ErrorAction Stop } | Should -Throw '*An IP address must be provided*'
        }
    }

    It 'Should complete the progress bar it starts' {
        Get-Subnet -IP 10.1.2.3/30 | Out-Null

        Should -Invoke Write-Progress -ModuleName Subnet -Times 1 -Exactly -ParameterFilter { $Completed }
    }

    Context 'Mask given twice' {

        It 'Should throw when -MaskBits conflicts with the mask in -IP' {
            { Get-Subnet -IP 10.0.0.0/24 -MaskBits 30 -ErrorAction Stop } | Should -Throw "*'10.0.0.0/24' conflicts with the specified subnet mask of 30*"
            { Get-Subnet -IP 10.0.0.0/24 -MaskBits 0 -ErrorAction Stop } | Should -Throw '*conflicts with*'
        }

        It 'Should accept matching masks' {
            (Get-Subnet -IP 10.0.0.0/24 -MaskBits 24).MaskBits | Should -Be 24
        }
    }

    Context 'Invalid -MaskBits' {

        # As an [int] parameter, $null, '' and ' ' were silently converted to 0, i.e. a /0 network.
        It "Should throw for -MaskBits <Label> rather than treating it as /0" -ForEach @(
            @{ Label = '$null'; MaskBits = $null }
            @{ Label = "''"; MaskBits = '' }
            @{ Label = "' '"; MaskBits = ' ' }
            @{ Label = "'abc'"; MaskBits = 'abc' }
            @{ Label = '33'; MaskBits = 33 }
            @{ Label = '-1'; MaskBits = -1 }
            @{ Label = '24.5'; MaskBits = 24.5 }
        ) {
            { Get-Subnet -IP 10.1.2.3 -MaskBits $MaskBits -ErrorAction Stop } | Should -Throw '*is not a valid subnet mask*'
        }

        It 'Should accept -MaskBits as an integer or a numeric string' {
            (Get-Subnet -IP 10.1.2.3 -MaskBits 24).MaskBits | Should -Be 24
            (Get-Subnet -IP 10.1.2.3 -MaskBits '24').MaskBits | Should -Be 24
            (Get-Subnet -IP 10.1.2.3 -CIDR 0 -Force:$false).MaskBits | Should -Be 0
        }
    }

    Context 'Mask cannot be inferred' {

        $TestCases = @(
            @{'IP' = '224.1.2.3'; 'Class' = 'D' }
            @{'IP' = '240.1.2.3'; 'Class' = 'E' }
        )

        It "Should throw when no mask is given for a Class <Class> address" -TestCases $TestCases {
            { Get-Subnet -IP $IP -ErrorAction Stop } | Should -Throw
        }
    }

    Context 'Single-digit masks given via IP/Mask notation' {

        # Regression test: when the mask comes from splitting a combined "IP/Mask" string rather than
        # from -MaskBits, it must be cast to [int]. Left as a string, "-ge 16" and "-ge 31" below compare
        # lexicographically rather than numerically, so e.g. '8' -ge 16 and '8' -ge 31 are both $true --
        # silently skipping the warning below AND skipping full host enumeration in favour of treating the
        # network like a /31, for any single-digit mask (/0 - /9).
        $TestCases = @(
            @{ CIDR = '10.0.0.0/8'; Count = 16777214 }
            @{ CIDR = '10.0.0.0/9'; Count = 8388606 }
        )

        It "Should not enumerate host addresses for <CIDR> without -Force, but should still calculate HostAddressCount" -TestCases $TestCases {
            $Result = Get-Subnet -IP $CIDR

            $Result.HostAddresses | Should -BeNullOrEmpty
            $Result.HostAddressCount | Should -Be $Count
        }
    }
}