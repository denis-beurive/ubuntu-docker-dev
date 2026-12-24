# Using the Docker image

This image contains the following development tools:
- Go
- Rust
- CMake (the new version of `cmake` is installed under `/usr/local/bin`)
- Valgrind
- gdbgui

## Build the image

```cmd
docker build --tag ubuntu-dev-noble --progress=plain .
```

> - Useful command: `docker system prune -a` (this will clean the cache).
> - The option `--progress=plain` is useful for debugging (not mandatory).

## Start a container

The script [start-env.bat](start-env.bat) starts a container.

> The script [create-network.bat](create-network.bat) shows how to create a local network containing 3 hosts.

## Change permission of the private key and extract the public key

Open a CMD console and execute the following command line:

```cmd
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File ".\setup-ssh-keys.ps1" private.key public.key
```

- **Private key**: [private.key](private.key)
- **Public key**: [public.key](public.key)

## Connecting to the container using SSH

The OS is configured with 2 UNIX users:

| **User** | **Password** | **SSH connections using the private SSH key**                                                                                                                              | **SSH connection using password**                                                                        |
|----------|--------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------|
| `root`   | `root`       | `ssh -o StrictHostKeychecking=no -o UserKnownHostsFile=NUL -o PreferredAuthentications=publickey -o IdentitiesOnly=yes -o IdentityFile=private.key -p 2222 root@localhost` | `ssh -o UserKnownHostsFile=NUL -o StrictHostKeychecking=no -o IdentitiesOnly=yes -p 2222 root@localhost` |
| `dev`    | `dev`        | `ssh -o StrictHostKeychecking=no -o UserKnownHostsFile=NUL -o PreferredAuthentications=publickey -o IdentitiesOnly=yes -o IdentityFile=private.key -p 2222 dev@localhost`  | `ssh -o UserKnownHostsFile=NUL -o StrictHostKeychecking=no -o IdentitiesOnly=yes -p 2222 dev@localhost`  |

You can use the following scripts:
- [ssh-as-dev.bat](ssh-as-dev.bat)
- [ssh-as-root.bat](ssh-as-root.bat)

> `dev` is "_sudoer_".

> Make sure that the private key file has the right permission (`chmod 600 private.key`).
>
> You may need to clean the host SSH configuration:
>
> `ssh-keygen -f "%USERPROFILE%\.ssh\known_hosts" -R "[localhost]:2222"`.

## Copy file from and to the container 

From the host, download a file (stored on the container):

```bash
scp -o StrictHostKeychecking=no -o UserKnownHostsFile=NUL -o PreferredAuthentications=publickey -o IdentitiesOnly=yes -o IdentityFile=private.key -P 2222 dev@localhost:/path/to/file-to-download /path/to/downloaded-file
```

From the host, upload a file (stored on the host):

```bash
scp -o StrictHostKeychecking=no -o UserKnownHostsFile=NUL -o PreferredAuthentications=publickey -o IdentitiesOnly=yes -o IdentityFile=private.key -P 2222 /path/to/file-to-upload dev@localhost:/path/to/uploaded-file
```

## Using gdbgui

Connect to the container as user `dev`, then run the following commands:

```
cd app
make
gdbgui --host 0.0.0.0 --port 5000 ./app &
```

Open the following URL from your browser: [http://127.0.0.1:5000/dashboard](http://127.0.0.1:5000/dashboard)

> **WARNING**: the URL starts with "**127.0.0.1**" (**and nothing else**) !!!

## Troubleshooting (under Windows)

### Path to the Docker data

`%appdata%\Docker`

### Docker Desktop - Unexpected WSL error

See: [this document](https://github.com/microsoft/WSL/issues/11273)

```
C:>wsl --status
Le service ne peut pas être démarré parce qu’il est désactivé ou qu’aucun périphérique activé ne lui est associé.
Code d’erreur : Wsl/0x80070422
```

Start `CMD.EXE` as administrator, and then:

```
C:>sc.exe config wslservice start= demand
```

Optional:

```
wsl -d Ubuntu -- /bin/true
echo %ERRORLEVEL%
```

> For your information, I found that the problem arose after my antivirus (AVAST) performed a system cleanup.

## Docker tips

```
docker desktop logs --boot 0 --priority 2
```

# Resources

* [StackOverflow](https://stackoverflow.com/questions/75675823/docker-build-script-to-execute-does-not-exist-but-it-actually-exists-works): a workaround for a strange problem on Windows only.
* [StackOverflow](https://stackoverflow.com/questions/54397706/how-to-output-a-multiline-string-in-dockerfile-with-a-single-command): multiline string in a `Dockerfile`.
