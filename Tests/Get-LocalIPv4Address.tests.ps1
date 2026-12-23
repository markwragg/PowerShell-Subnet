Describe "Get-LocalIPv4Address PS$PSVersion" {

    BeforeAll {
        if (-not (Get-Module -Name 'Subnet')) {
            Import-Module $PSScriptRoot\..\Subnet
        }

        function New-FakeInterface ($IP, $Gateway, $Status = 'Up', $Type = 'Ethernet') {
            $Properties = [pscustomobject]@{
                UnicastAddresses = @($IP | ForEach-Object {
                        [pscustomobject]@{ Address = [ipaddress]$_; IPv4Mask = [ipaddress]'255.255.255.0' }
                    })
                GatewayAddresses = @($Gateway | Where-Object { $_ } | ForEach-Object {
                        [pscustomobject]@{ Address = [ipaddress]$_ }
                    })
            }
            [pscustomobject]@{ OperationalStatus = $Status; NetworkInterfaceType = $Type; Properties = $Properties } |
                Add-Member -MemberType ScriptMethod -Name GetIPProperties -Value { $this.Properties } -PassThru
        }

        function Get-Selected ($Interfaces) {
            InModuleScope Subnet -Parameters @{ Interfaces = $Interfaces } {
                Get-LocalIPv4Address -NetworkInterface $Interfaces
            }
        }
    }

    It 'Should prefer an interface with an IPv4 gateway over an earlier one without' {
        $Result = Get-Selected @(
            (New-FakeInterface -IP '172.20.0.1')
            (New-FakeInterface -IP '10.8.0.2' -Gateway '0.0.0.0')
            (New-FakeInterface -IP '10.9.0.2' -Gateway 'fe80::1')
            (New-FakeInterface -IP 'fe80::2', '192.168.1.50' -Gateway '192.168.1.1')
        )

        $Result.IPAddress | Should -Be '192.168.1.50'
        $Result.PrefixLength | Should -Be 24
    }

    It 'Should prefer an address without a gateway over a link-local one' {
        (Get-Selected @(
            (New-FakeInterface -IP '169.254.1.1')
            (New-FakeInterface -IP '10.0.0.5')
        )).IPAddress | Should -Be '10.0.0.5'
    }

    It 'Should use a link-local address if it is the only one' {
        (Get-Selected @(New-FakeInterface -IP '169.254.1.1')).IPAddress | Should -Be '169.254.1.1'
    }

    It 'Should use the first of several equally suitable interfaces' {
        (Get-Selected @(
            (New-FakeInterface -IP '10.0.0.5' -Gateway '10.0.0.1')
            (New-FakeInterface -IP '10.0.1.5' -Gateway '10.0.1.1')
        )).IPAddress | Should -Be '10.0.0.5'
    }

    It 'Should return nothing when only down, loopback or IPv6 interfaces exist' {
        Get-Selected @(
            (New-FakeInterface -IP '10.0.0.5' -Gateway '10.0.0.1' -Status 'Down')
            (New-FakeInterface -IP '127.0.0.1' -Type 'Loopback')
            (New-FakeInterface -IP 'fe80::2')
        ) | Should -BeNullOrEmpty
    }
}
