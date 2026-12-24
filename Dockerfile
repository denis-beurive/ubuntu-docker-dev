FROM ubuntu:noble

USER root
RUN (echo 'APT::Install-Suggests "0";' >> /etc/apt/apt.conf.d/00-docker)
RUN (echo 'APT::Install-Recommends "0";' >> /etc/apt/apt.conf.d/00-docker)
RUN apt-get update && \
    apt-get install -y ssh \
    expect\
    wget \
    build-essential \
    software-properties-common \
    openssl \
    man-db \
    git \
    gdb \
    manpages-dev \
    manpages-posix \
    manpages-posix-dev \
    autoconf \
    automake \
    libtool \
    libssl-dev \
    libc6-dbg \
    clang-format \
    doxygen \
    graphviz \
    sudo \
    dos2unix \
    libxml2-utils \
    zip \
    unzip \
    locate \
    jq \
    tree \
    vim \
    curl \
    iputils-ping \
    net-tools && \
    apt clean

# -----------------------------------------------------------------
# Create and configure users.
# -----------------------------------------------------------------

USER root
RUN useradd -rm -d /home/dev -s /bin/bash -g root -G sudo -u 2000 dev && \
    echo 'dev:dev' | chpasswd && \
    echo 'root:root' | chpasswd

# -----------------------------------------------------------------
# Configure SSH server.
# -----------------------------------------------------------------

USER root
RUN ssh-keygen -A; \
    sed -i 's/UsePAM yes/#UsePAM yes/g' /etc/ssh/sshd_config; \
    sed -i 's/#PermitRootLogin yes/PermitRootLogin yes/' /etc/ssh/sshd_config; \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config; \
    sed -iE 's/\s*#\s*PermitRootLogin .*/PermitRootLogin yes/' /etc/ssh/sshd_config; \
    mkdir -p /root/.ssh/; \
    echo "StrictHostKeyChecking=no" > /root/.ssh/config; \
    echo "UserKnownHostsFile=/dev/null" >> /root/.ssh/config;

# For some unknown reason, if we copy the file "/tmp/install_ssh_keys.sh" from the host to the container, from a Windows host (only), it fails.
# The workaroud is to generate the file here.
#
# See:
#
# https://stackoverflow.com/questions/75675823/docker-build-script-to-execute-does-not-exist-but-it-actually-exists-works
# and
# https://stackoverflow.com/questions/54397706/how-to-output-a-multiline-string-in-dockerfile-with-a-single-command

USER root
COPY public.key /tmp/public.key
RUN dos2unix /tmp/public.key
COPY install_ssh_keys.sh /tmp/install_ssh_keys.sh
RUN chmod a+xwr /tmp/install_ssh_keys.sh && \
    chown dev:root /tmp/install_ssh_keys.sh && \
    dos2unix /tmp/install_ssh_keys.sh

USER dev
RUN /tmp/install_ssh_keys.sh

USER root
RUN /tmp/install_ssh_keys.sh
RUN rm /tmp/install_ssh_keys.sh /tmp/public.key

# -----------------------------------------------------------------
# Install RUST compilation toolchain.
# -----------------------------------------------------------------

USER dev
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
ENV RUST_BIN_DIR="/home/dev/.cargo/bin"
ENV PATH="${RUST_BIN_DIR}:${PATH}"
RUN rustup update

# For an SSH session to be well configured, we need to update the file "~/.bashrc".
RUN echo "export PATH=\"${RUST_BIN_DIR}:\${PATH}\"" >> /home/dev/.bashrc

# -----------------------------------------------------------------
# Install GO compilation toolchain.
# -----------------------------------------------------------------

ENV GO_VERSION="https://go.dev/dl/go1.27.5.linux-amd64.tar.gz"

USER root
RUN curl --fail --silent --show-error --location \
         --url "${GO_VERSION}" \
         --output '/tmp/go.tar.gz' \
    && rm -rf /usr/local/go \
    && tar -C /usr/local -xzf /tmp/go.tar.gz \
    && rm /tmp/go.tar.gz
ENV GO_BIN_DIR="/usr/local/go/bin"
ENV PATH="${GO_BIN_DIR}:${PATH}"

# For an SSH session to be well configured, we need to update the file "~/.bashrc".
USER dev
RUN echo "export PATH=\"${GO_BIN_DIR}:\${PATH}\"" >> /home/dev/.bashrc

# -----------------------------------------------------------------
# Update CMAKE. Use "cmake --version" to check.
# The new version of "cmake" is installed under "/usr/local/bin".
# The original version will still be under "/usr/bin".
# -----------------------------------------------------------------

ENV CMAKE_VERSION="4.5.2"
ENV CMAKE_URL="https://github.com/Kitware/CMake/releases/download/v${CMAKE_VERSION}/cmake-${CMAKE_VERSION}.tar.gz"
ENV CMAKE_DIR_NAME="cmake-${CMAKE_VERSION}"

USER root
WORKDIR /tmp
RUN curl --fail --silent --show-error --location \
         --url "${CMAKE_URL}" \
         --output '/tmp/cmake.tar.gz'
RUN tar -zxvf cmake.tar.gz
WORKDIR "/tmp/${CMAKE_DIR_NAME}"
RUN ./bootstrap && gmake && make install
WORKDIR /tmp
RUN rm -rf "/tmp/${CMAKE_DIR_NAME}" "/tmp/cmake.tar.gz"

# -----------------------------------------------------------------
# Install Valgrind
# -----------------------------------------------------------------

ENV VALGRIND_VERSION="3.28.1"
ENV VALGRIND_URL="https://sourceware.org/pub/valgrind/valgrind-${VALGRIND_VERSION}.tar.bz2"
ENV VALGRIND_DIR_NAME="valgrind-${VALGRIND_VERSION}"

USER root
WORKDIR /tmp
RUN curl --fail --silent --show-error --location \
         --url "${VALGRIND_URL}" \
         --output '/tmp/valgrind.tar.bz2'
RUN bzip2 -d valgrind.tar.bz2
RUN tar -xvf valgrind.tar
WORKDIR "/tmp/${VALGRIND_DIR_NAME}"
RUN ./configure
RUN make && make install
WORKDIR /tmp
RUN rm -rf "/tmp/${VALGRIND_DIR_NAME}" "/tmp/valgrind.tar" "/tmp/valgrind.tar.bz2"

# -----------------------------------------------------------------
# Install GDBGUI (for users "root" and "dev")
# -----------------------------------------------------------------

USER root
RUN apt-get install -y pipx
RUN pipx install gdbgui
RUN pipx upgrade gdbgui
RUN pipx ensurepath

USER dev
RUN pipx install gdbgui
RUN pipx upgrade gdbgui
RUN pipx ensurepath

# Create the sample test program for GDBGUI
RUN mkdir /home/dev/app
USER root
COPY data/app.c /home/dev/app/app.c
COPY data/Makefile /home/dev/app/Makefile
RUN chown dev:root /home/dev/app/*
RUN chmod a+wxr /home/dev/app/*
RUN dos2unix /home/dev/app/app.c
RUN dos2unix /home/dev/app/Makefile

# -----------------------------------------------------------------
# Create mount point
# -----------------------------------------------------------------

USER dev
RUN mkdir /home/dev/host
RUN chmod a+wxr /home/dev/host

# -----------------------------------------------------------------
# Configure the system for SSH
# Look at the SSHD startup script "/etc/init.d/ssh".
# This script prepares the environment for the SSH daemon to start.
# -----------------------------------------------------------------

USER root
RUN mkdir /run/sshd && chmod 0755 /run/sshd

# -----------------------------------------------------------------
# Configure the boot
# -----------------------------------------------------------------

USER root
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh && dos2unix /entrypoint.sh

# -----------------------------------------------------------------
# Update tools and environments.
# -----------------------------------------------------------------

USER root
RUN updatedb

# -----------------------------------------------------------------
# Start the SSH daemon.
# -----------------------------------------------------------------

STOPSIGNAL SIGTERM
CMD ["/usr/sbin/sshd", "-D"]
ENTRYPOINT ["/entrypoint.sh"]

