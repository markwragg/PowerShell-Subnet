# Test-IPInSubnet

## SYNOPSIS
Use to determine if a given IP address, or a whole subnet, is within one or more subnets.

## SYNTAX

```
Test-IPInSubnet [-IP] <String> [-Subnet] <String[]> [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
Returns $true if the given IP address is within any of the specified subnets, otherwise $false.
The network and broadcast addresses of a subnet are considered to be within it.

If -IP is itself a subnet in slash notation, returns $true only if all of it is within a single one
of the specified subnets.

## EXAMPLES

### EXAMPLE 1
```
Test-IPInSubnet -IP 10.1.2.3 -Subnet 10.1.0.0/16
```

Result
------
True

### EXAMPLE 2
```
Test-IPInSubnet -IP 10.1.0.0/16 -Subnet 10.1.2.0/24
```

Result
------
False

### EXAMPLE 3
```
'10.1.2.3','8.8.8.8' | Test-IPInSubnet -Subnet 10.0.0.0/8,192.168.0.0/16
```

Result
------
True
False

## PARAMETERS

### -IP
The IP address, or subnet in slash notation, to test.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: True
Position: 1
Default value: None
Accept pipeline input: True (ByValue)
Accept wildcard characters: False
```

### -Subnet
One or more subnets to test against, in slash notation.
The mask is required, it is not inferred
from the address class.

```yaml
Type: String[]
Parameter Sets: (All)
Aliases:

Required: True
Position: 2
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -ProgressAction
{{Fill ProgressAction Description}}

```yaml
Type: ActionPreference
Parameter Sets: (All)
Aliases: proga

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable.
For more information, see about_CommonParameters (http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

## RELATED LINKS
