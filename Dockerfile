FROM ubuntu:22.04

# Set environment to non-interactive
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    git \
    wget \
    bash \
    bats \
    build-essential \
    zip \
    unzip \
    tar \
    ca-certificates \
    software-properties-common \
    libpam-fprintd \
    fprintd \
    && rm -rf /var/lib/apt/lists/*

# Install Go
ARG GO_VERSION=1.22.5
RUN wget -q https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz -O /tmp/go.tar.gz && \
    tar -C /usr/local -xzf /tmp/go.tar.gz && \
    rm /tmp/go.tar.gz

# Set Go environment
ENV PATH=/usr/local/go/bin:$PATH
ENV GOPATH=/go
ENV PATH=$GOPATH/bin:$PATH

# Create working directory
WORKDIR /app

# Copy project files
COPY . /app

# Build the project for Linux
RUN make build

# Build Linux binaries specifically
RUN make release-linux-amd64

# Set up test environment
RUN mkdir -p /home/testuser/.config/mole && \
    mkdir -p /home/testuser/.cache && \
    mkdir -p /home/testuser/.local/share

# Create test user
RUN useradd -m -s /bin/bash testuser && \
    chown -R testuser:testuser /app /home/testuser

USER testuser

# Set up PATH for the test user
ENV PATH=/app/bin:/usr/local/go/bin:$PATH

# Verify binaries exist and are executable
RUN ls -la /app/bin/ && \
    file /app/bin/analyze-go && \
    file /app/bin/status-go

# Test the help command
RUN /app/mole --help || true

# Default command
CMD ["/bin/bash"]
