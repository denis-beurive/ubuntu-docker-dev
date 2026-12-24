SET PWD=%~dp0
SET PWD=%PWD:~0,-1%

ssh -o StrictHostKeychecking=no -o UserKnownHostsFile=NUL -o PreferredAuthentications=publickey -o IdentitiesOnly=yes -o IdentityFile=%PWD%\private.key -p 2222 root@localhost
