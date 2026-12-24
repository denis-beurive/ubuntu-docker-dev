#!/bin/bash
#
# The set -e option instructs bash to immediately exit if any command has a
# non-zero exit status. 

set -e

if [ -z ${HOME+x} ]; then
    echo "FATAL: variable HOME is NOT defined! What is wrong!";
    exit 1
fi

# -------------------------------------------------
# Configuration
# -------------------------------------------------

# Doc: https://www.thedigitalcatonline.com/blog/2018/04/25/rsa-keys/
#
# Note: the last "field" of the public key (here: "denis@lab") is is a comment, and can be 
#       changed or ignored at will. It is set to "user@host" by default by ssh-keygen.
#       See: https://serverfault.com/questions/743548/what-significance-does-the-user-host-at-the-end-of-an-ssh-public-key-file-hold

SSH_PUB_KEY=$(cat /tmp/public.key)
declare -r SSH_PUB_KEY

# -------------------------------------------------
# End of configuration
# -------------------------------------------------

declare -r SSH_DIR="${HOME}/.ssh"

# Create the ".ssh" directory if necessary.
if [ ! -d "${SSH_DIR}" ]; then
    echo "Create directory \"${SSH_DIR}\""
    mkdir "${SSH_DIR}"
    chmod 0700 "${SSH_DIR}"
fi

cd "${SSH_DIR}"
echo "${SSH_PUB_KEY}" >> authorized_keys
chmod 0444 authorized_keys
cd "${HOME}"
