# Join-Subnet

## SYNOPSIS
Joins subnets into the fewest subnets that cover exactly the same addresses.

## SYNTAX

```
Join-Subnet [-Subnet] <String[]> [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
Combines adjacent subnets, and removes any that are duplicates of, or within, the others.
Returns
the resulting subnets in address order, as strings in slash notation, which can be piped to
Get-Subnet or Get-SubnetHostAddress.

The result never includes an address that wasn't in the subnets specified.
This means it can be more
than one subnet, and that some adjacent subnets can't be joined.
For example 10.0.1.0/24 and
10.0.2.0/24 are returned as they are, because no single subnet covers only those addresses: a /23
has to start at an even number in the third octet, e.g.
10.0.0.0/23 or 10.0.2.0/23.

An invalid subnet is reported as a non-terminating error, and the result is based on the remaining
subnets.
Use -ErrorAction Stop if an incomplete result would be a problem, e.g.
for firewall rules.

## EXAMPLES

### EXAMPLE 1
```
Join-Subnet 10.0.0.0/24, 10.0.1.0/24
```

Result
------
10.0.0.0/23

### EXAMPLE 2
```
'10.0.0.0/24', '10.0.1.0/24', '10.0.2.0/24' | Join-Subnet
```

Result
------
10.0.0.0/23
10.0.2.0/24

### EXAMPLE 3
```
Join-Subnet 10.0.0.0/8, 10.1.2.0/24, 192.168.0.0/16
```

Result
------
10.0.0.0/8
192.168.0.0/16

Description
-----------
10.1.2.0/24 is not returned because it is within 10.0.0.0/8.

## PARAMETERS

### -Subnet
The subnets to join, in slash notation and in any order.
The mask is required, it is not inferred
from the address class.

```yaml
Type: String[]
Parameter Sets: (All)
Aliases:

Required: True
Position: 1
Default value: None
Accept pipeline input: True (ByValue)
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
