Describe "Join-Subnet PS$PSVersion" {

    BeforeAll {
        if (-not (Get-Module -Name 'Subnet')) {
            Import-Module $PSScriptRoot\..\Subnet
        }
    }

    It 'Should join <Label>' -ForEach @(
        @{ Label = 'two adjacent subnets'; Subnet = '10.0.0.0/24', '10.0.1.0/24'; Expected = '10.0.0.0/23' }
        @{ Label = 'subnets in any order'; Subnet = '10.0.3.0/24', '10.0.0.0/24', '10.0.2.0/24', '10.0.1.0/24'; Expected = '10.0.0.0/22' }
        @{ Label = 'subnets of different sizes'; Subnet = '10.0.0.0/25', '10.0.0.128/26', '10.0.0.192/26'; Expected = '10.0.0.0/24' }
        @{ Label = 'an odd number of subnets into more than one'; Subnet = '10.0.0.0/24', '10.0.1.0/24', '10.0.2.0/24'; Expected = '10.0.0.0/23', '10.0.2.0/24' }
        @{ Label = 'an unaligned range into the fewest subnets'; Subnet = '10.0.1.0/24', '10.0.2.0/24', '10.0.3.0/24', '10.0.4.0/24'; Expected = '10.0.1.0/24', '10.0.2.0/23', '10.0.4.0/24' }
        @{ Label = 'single addresses'; Subnet = '1.2.3.4/32', '1.2.3.5/32'; Expected = '1.2.3.4/31' }
        @{ Label = 'the whole address space'; Subnet = '128.0.0.0/1', '0.0.0.0/1'; Expected = '0.0.0.0/0' }
        @{ Label = 'subnets at the end of the address space'; Subnet = '255.255.255.254/32', '255.255.255.255/32'; Expected = '255.255.255.254/31' }
    ) {
        Join-Subnet -Subnet $Subnet | Should -Be $Expected
    }

    It 'Should not join <Label>' -ForEach @(
        @{ Label = 'adjacent subnets that are not aligned'; Subnet = '10.0.1.0/24', '10.0.2.0/24' }
        @{ Label = 'subnets with a gap between them'; Subnet = '10.0.0.0/24', '10.0.2.0/24' }
        @{ Label = 'a single subnet'; Subnet = '10.0.0.0/24' }
        @{ Label = 'a single /0'; Subnet = '0.0.0.0/0' }
    ) {
        Join-Subnet -Subnet $Subnet | Should -Be $Subnet
    }

    It 'Should remove <Label>' -ForEach @(
        @{ Label = 'duplicates'; Subnet = '10.0.0.0/24', '10.0.0.0/24'; Expected = '10.0.0.0/24' }
        @{ Label = 'a subnet within another'; Subnet = '10.1.2.0/24', '10.0.0.0/8', '192.168.0.0/16'; Expected = '10.0.0.0/8', '192.168.0.0/16' }
        @{ Label = 'a subnet with the same start address as a larger one'; Subnet = '10.0.0.0/24', '10.0.0.0/16'; Expected = '10.0.0.0/16' }
        @{ Label = 'host bits'; Subnet = '10.0.0.5/24', '10.0.1.7/24'; Expected = '10.0.0.0/23' }
    ) {
        Join-Subnet -Subnet $Subnet | Should -Be $Expected
    }

    It 'Should sort by address rather than as text' {
        Join-Subnet 100.0.0.0/24, 20.0.0.0/24, 3.0.0.0/24 | Should -Be @('3.0.0.0/24', '20.0.0.0/24', '100.0.0.0/24')
    }

    It 'Should reverse Split-Subnet via the pipeline' {
        Split-Subnet 10.1.0.0/16 -NewMaskBits 24 | Join-Subnet | Should -Be '10.1.0.0/16'
    }

    It 'Should return subnets that Get-Subnet accepts' {
        ('10.0.0.0/24', '10.0.1.0/24' | Join-Subnet | Get-Subnet).BroadcastAddress | Should -Be '10.0.1.255'
    }

    It 'Should write a non-terminating error for each invalid subnet and join the rest' {
        $Subnets = '10.0.0.0/24', 'blah', '10.0.0.0', '10.0.0.0/33', '10.0.1.0/24'

        $Subnets | Join-Subnet -ErrorAction SilentlyContinue -ErrorVariable PipelineErrors | Should -Be '10.0.0.0/23'
        $PipelineErrors | Should -HaveCount 3

        Join-Subnet $Subnets -ErrorAction SilentlyContinue -ErrorVariable ParameterErrors | Should -Be '10.0.0.0/23'
        $ParameterErrors | Should -HaveCount 3
    }

    It 'Should throw for an invalid subnet with -ErrorAction Stop' {
        { '10.0.0.0/24', '10.0.1.0' | Join-Subnet -ErrorAction Stop } | Should -Throw '*does not have a subnet mask*'
    }

    It 'Should return nothing if every subnet is invalid' {
        Join-Subnet blah -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}
