Describe "Test-IPInSubnet PS$PSVersion" {

    BeforeAll {
        if (-not (Get-Module -Name 'Subnet')) {
            Import-Module $PSScriptRoot\..\Subnet
        }
    }

    It "Should return <Expected> for <IP> in <Subnet>" -ForEach @(
        @{ IP = '10.1.2.3'; Subnet = '10.1.0.0/16'; Expected = $true }
        @{ IP = '10.1.0.0'; Subnet = '10.1.0.0/16'; Expected = $true }
        @{ IP = '10.1.255.255'; Subnet = '10.1.0.0/16'; Expected = $true }
        @{ IP = '10.0.255.255'; Subnet = '10.1.0.0/16'; Expected = $false }
        @{ IP = '10.2.0.0'; Subnet = '10.1.0.0/16'; Expected = $false }
        @{ IP = '10.1.2.3'; Subnet = '10.1.99.99/16'; Expected = $true }
        @{ IP = '255.255.255.255'; Subnet = '0.0.0.0/0'; Expected = $true }
        @{ IP = '1.2.3.4'; Subnet = '1.2.3.4/32'; Expected = $true }
        @{ IP = '1.2.3.5'; Subnet = '1.2.3.4/32'; Expected = $false }
        @{ IP = '1.2.3.5'; Subnet = '1.2.3.4/31'; Expected = $true }
        @{ IP = '192.168.1.1'; Subnet = '10.0.0.0/8', '192.168.0.0/16'; Expected = $true }
        @{ IP = '8.8.8.8'; Subnet = '10.0.0.0/8', '192.168.0.0/16'; Expected = $false }
        @{ IP = '10.1.2.0/24'; Subnet = '10.1.0.0/16'; Expected = $true }
        @{ IP = '10.1.0.0/16'; Subnet = '10.1.0.0/16'; Expected = $true }
        @{ IP = '10.1.0.0/16'; Subnet = '10.1.2.0/24'; Expected = $false }
        @{ IP = '10.1.0.0/16'; Subnet = '10.1.0.0/24'; Expected = $false }
    ) {
        $Result = Test-IPInSubnet -IP $IP -Subnet $Subnet
        $Result | Should -BeOfType [bool]
        $Result | Should -Be $Expected
    }

    It 'Should accept positional parameters' {
        Test-IPInSubnet 10.1.2.3 10.1.0.0/16 | Should -BeTrue
    }

    It 'Should write a non-terminating error for an invalid IP and carry on with the rest of the pipeline' {
        $Result = '10.1.2.3', 'blah', '10.1.2.3/33', '8.8.8.8' | Test-IPInSubnet -Subnet 10.0.0.0/8 -ErrorAction SilentlyContinue -ErrorVariable Errors

        $Result | Should -Be @($true, $false)
        $Errors | Should -HaveCount 2
    }

    It "Should throw for the invalid subnet '<Subnet>'" -ForEach @(
        @{ Subnet = '10.0.0.0'; Message = '*does not have a subnet mask*' }
        @{ Subnet = '10.0.0.0/33'; Message = '*does not have a valid subnet mask*' }
        @{ Subnet = '/24'; Message = '*is not a valid IPv4 address*' }
    ) {
        { Test-IPInSubnet -IP 10.1.2.3 -Subnet $Subnet -ErrorAction Stop } | Should -Throw $Message
    }

    It 'Should report an invalid subnet once and return no results' {
        $Result = '10.1.2.3', '8.8.8.8' | Test-IPInSubnet -Subnet '10.0.0.0/8', 'blah' -ErrorAction SilentlyContinue -ErrorVariable Errors

        $Result | Should -BeNullOrEmpty
        $Errors | Should -HaveCount 1
    }
}
