# Description:
#
#   This script executes the following actions:
#   1. Set the correct ownership and permissions on the private key.
#   2. Extract the public key from the private one.
#
# Usage from a CMD console:
#
#   powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File ".\setup-ssh-keys.ps1" private.key public.key

# Parse the command line.
$script_name = Split-Path -Leaf $PSCommandPath
if ($args.Count -ne 2) {
     throw "Usage : .\$script_name <private key> <pubic key>"
}
$private_key = $args[0]
$public_key = $args[1]

$ErrorActionPreference = 'Stop'

$file = Get-Item -LiteralPath $private_key
$sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User
$acl = $file.GetAccessControl()

$ownerSid = $acl.GetOwner([System.Security.Principal.SecurityIdentifier])
if ($ownerSid.Value -ne $sid.Value) {
    throw "Le compte courant n'est pas propriétaire de '$($file.FullName)' (SID : $ownerSid)."
}

$acl.SetSecurityDescriptorSddlForm(
    "D:P(A;;FA;;;$($sid.Value))",
    [System.Security.AccessControl.AccessControlSections]::Access
)
$file.SetAccessControl($acl)

icacls.exe $file.FullName


