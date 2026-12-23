# Split-Subnet

## SYNOPSIS
Splits a subnet into smaller subnets of equal size.

## SYNTAX

### NewMaskBits (Default)
```
Split-Subnet [-Subnet] <String> [-NewMaskBits] <Object> [-ProgressAction <ActionPreference>]
 [<CommonParameters>]
```

### Count
```
Split-Subnet [-Subnet] <String> -Count <Int64> [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
Returns the subnets that a given subnet divides into, as strings in slash notation, which can be
piped to Get-Subnet or Get-SubnetHostAddress.
Specify either the mask of the new subnets, or how
many to split the subnet into.

## EXAMPLES

### EXAMPLE 1
```
Split-Subnet 10.0.0.0/22 -NewMaskBits 24
```

Result
------
10.0.0.0/24
10.0.1.0/24
10.0.2.0/24
10.0.3.0/24

### EXAMPLE 2
```
Split-Subnet 192.168.1.0/24 -Count 2
```

Result
------
192.168.1.0/25
192.168.1.128/25

### EXAMPLE 3
```
Split-Subnet 10.0.0.0/22 -NewMaskBits 24 | Get-Subnet
```

Description
-----------
Returns the subnet details for each of the new subnets.

## PARAMETERS

### -Subnet
The subnet to split, in slash notation.
The mask is required, it is not inferred from the address
class.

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

### -NewMaskBits
The numerical representation of the subnet mask of the new subnets.
Can't be smaller than the mask
of the subnet being split.

```yaml
Type: Object
Parameter Sets: NewMaskBits
Aliases:

Required: True
Position: 2
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Count
The number of subnets to split the subnet into.
Must be a power of 2 (e.g.
2, 4, 8), as a subnet
can't be divided equally into any other number of subnets.

```yaml
Type: Int64
Parameter Sets: Count
Aliases:

Required: True
Position: Named
Default value: 0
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
