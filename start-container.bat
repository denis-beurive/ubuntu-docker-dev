@echo off
setlocal enabledelayedexpansion

SET PWD=%~dp0
SET PWD=%PWD:~0,-1%
SET SSH_KEY="%PWD%\private.key"
SET CONTAINER_NAME="ubuntu-dev-noble"

docker run --detach ^
           --net=bridge ^
           --interactive ^
           --tty ^
           --rm ^
           --publish 2222:22/tcp ^
           --publish 8888:8888/tcp ^
           --volume="%cd%:/home/dev/host" ^
           %CONTAINER_NAME%
