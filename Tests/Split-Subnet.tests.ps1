Describe "Split-Subnet PS$PSVersion" {

    BeforeAll {
        if (-not (Get-Module -Name 'Subnet')) {
            Import-Module $PSScriptRoot\..\Subnet
        }

        Mock Write-Warning {} -ModuleName Subnet
    }

    It 'Should split <Subnet> into /<NewMaskBits> subnets' -ForEach @(
        @{ Subnet = '10.0.0.0/22'; NewMaskBits = 24; Expected = '10.0.0.0/24', '10.0.1.0/24', '10.0.2.0/24', '10.0.3.0/24' }
        @{ Subnet = '10.0.1.2/23'; NewMaskBits = '24'; Expected = '10.0.0.0/24', '10.0.1.0/24' }
        @{ Subnet = '0.0.0.0/0'; NewMaskBits = 1; Expected = '0.0.0.0/1', '128.0.0.0/1' }
        @{ Subnet = '255.255.255.252/30'; NewMaskBits = 32; Expected = '255.255.255.252/32', '255.255.255.253/32', '255.255.255.254/32', '255.255.255.255/32' }
        @{ Subnet = '10.0.0.0/24'; NewMaskBits = 24; Expected = '10.0.0.0/24' }
    ) {
        Split-Subnet -Subnet $Subnet -NewMaskBits $NewMaskBits | Should -Be $Expected
    }

    It 'Should split <Subnet> into <Count> subnets' -ForEach @(
        @{ Subnet = '192.168.1.0/24'; Count = 1; Expected = '192.168.1.0/24' }
        @{ Subnet = '192.168.1.0/24'; Count = 2; Expected = '192.168.1.0/25', '192.168.1.128/25' }
        @{ Subnet = '10.0.0.0/8'; Count = 4; Expected = '10.0.0.0/10', '10.64.0.0/10', '10.128.0.0/10', '10.192.0.0/10' }
        @{ Subnet = '1.2.3.4/32'; Count = 1; Expected = '1.2.3.4/32' }
        @{ Subnet = '1.2.3.4/31'; Count = 2; Expected = '1.2.3.4/32', '1.2.3.5/32' }
    ) {
        Split-Subnet -Subnet $Subnet -Count $Count | Should -Be $Expected
    }

    It 'Should split a /16 into 256 /24 subnets that Get-Subnet accepts' {
        $Result = Split-Subnet 10.1.0.0/16 24
        $Result | Should -HaveCount 256
        $Result[-1] | Should -Be '10.1.255.0/24'
        ($Result | Select-Object -Last 1 | Get-Subnet).BroadcastAddress | Should -Be '10.1.255.255'
    }

    It 'Should throw for -NewMaskBits <Label>' -ForEach @(
        @{ Label = "''"; NewMaskBits = ''; Message = '*is not a valid subnet mask*' }
        @{ Label = '33'; NewMaskBits = 33; Message = '*is not a valid subnet mask*' }
        @{ Label = '16'; NewMaskBits = 16; Message = "*can't be split into /16 subnets*" }
    ) {
        { Split-Subnet -Subnet 10.0.0.0/24 -NewMaskBits $NewMaskBits -ErrorAction Stop } | Should -Throw $Message
    }

    It 'Should throw for -Count <Count>' -ForEach @(
        @{ Count = 0; Message = '*Specify a power of 2*' }
        @{ Count = -2; Message = '*Specify a power of 2*' }
        @{ Count = [int64]::MinValue; Message = '*Specify a power of 2*' }
        @{ Count = 3; Message = "*can't be split into 3 equal subnets. Specify a power of 2, e.g. 4 to get at least 3." }
        @{ Count = 129; Message = '*e.g. 256 to get at least 129.' }
        @{ Count = 257; Message = '*too few addresses*' }
        @{ Count = 512; Message = '*too few addresses*' }
        @{ Count = [int64]::MaxValue; Message = '*too few addresses*' }
    ) {
        { Split-Subnet -Subnet 10.0.0.0/24 -Count $Count -ErrorAction Stop } | Should -Throw $Message
    }

    It 'Should write a non-terminating error for an invalid subnet and carry on with the rest of the pipeline' {
        $Result = '10.0.0.0/24', 'blah', '10.0.0.0', '10.0.0.0/33', '10.0.1.0/24' | Split-Subnet -Count 1 -ErrorAction SilentlyContinue -ErrorVariable Errors

        $Result | Should -Be @('10.0.0.0/24', '10.0.1.0/24')
        $Errors | Should -HaveCount 3
    }

    It 'Should warn only when there are more than 65536 subnets' {
        Split-Subnet 10.0.0.0/8 24 | Select-Object -First 1 | Should -Be '10.0.0.0/24'
        Should -Invoke Write-Warning -ModuleName Subnet -Times 0 -Exactly

        Split-Subnet 10.0.0.0/8 25 | Select-Object -First 1 | Should -Be '10.0.0.0/25'
        Should -Invoke Write-Warning -ModuleName Subnet -Times 1 -Exactly
    }
}
