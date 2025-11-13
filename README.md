# Multipass Development Environment

Reproducible Multipass instance configuration for development with X11 forwarding and shared directories.

## Features

- Automated instance creation with intelligent resource allocation (50% of host CPU/RAM)
- Ubuntu 24.04 LTS
- X11 forwarding pre-configured
- Shared directory between host and guest
- Idempotent operations (safe to run multiple times)
- Easy to reproduce on any machine

## Prerequisites

### Required

<!-- markdownlint-disable MD013 -->

- **Multipass**: Install from [multipass.run](https://multipass.run/)
  - macOS: `brew install multipass`
  - Linux: `snap install multipass`

<!-- markdownlint-enable MD013 -->

### Optional (for X11 forwarding on macOS)

<!-- markdownlint-disable MD013 -->

- **XQuartz**: Install from [xquartz.org](https://www.xquartz.org/)
  - `brew install --cask xquartz`
  - After installation, log out and log back in
  - In XQuartz preferences, go to Security tab and enable "Allow connections from network clients"

<!-- markdownlint-enable MD013 -->

## Quick Start

### First Time Setup

```bash
# Clone the repository
git clone https://github.com/YOUR_USERNAME/multipass.git
cd multipass

# Make the script executable
chmod +x multipass.sh

# Create and start the instance
./multipass.sh create
```

The script will automatically:

<!-- markdownlint-disable MD013 -->

- Detect your host machine resources
- Allocate 50% of CPU cores and RAM to the instance
- Create Ubuntu 24.04 LTS instance
- Configure X11 forwarding
- Mount `~/Multipass` directory as `~/host` in the instance
- Install development tools and utilities

<!-- markdownlint-enable MD013 -->

### Daily Usage

```bash
# Start the instance (if not running)
./multipass.sh start

# Open a shell
./multipass.sh shell

# Stop the instance when done
./multipass.sh stop
```

### Smart Default Behavior

Running the script without arguments intelligently handles your instance:

```bash
# If instance doesn't exist: creates it
# If instance exists but stopped: starts it
# If instance is running: shows status
./multipass.sh
```

## Available Commands

```bash
./multipass.sh create   # Create new instance (or start if exists)
./multipass.sh start    # Start existing instance
./multipass.sh stop     # Stop running instance
./multipass.sh shell    # Open shell in instance
./multipass.sh status   # Show instance status and details
./multipass.sh mount    # Mount shared directory
./multipass.sh delete   # Delete instance permanently
./multipass.sh help     # Show help message
```

### Command Details

**create**
Creates a new instance with automatic resource detection. If an instance already exists with the same name, it will start it instead. This command also:

<!-- markdownlint-disable MD013 -->

- Detects your system's CPU and RAM
- Allocates 50% of resources to the VM (minimum 2 CPUs, 2GB RAM)
- Creates `~/Multipass` directory if it doesn't exist
- Applies cloud-init configuration from `cloud-init.yaml`
- Mounts the shared directory automatically

<!-- markdownlint-enable MD013 -->

**start**
Starts a stopped instance and ensures the shared directory is mounted. Shows an error if the instance doesn't exist.

**stop**
Cleanly shuts down the running instance. Safe to use - all data is preserved.

**shell**
Opens an interactive shell session in the instance. If the instance is stopped, it will be started automatically. X11 forwarding is enabled by default.

**status**
Shows current instance state, resource allocation, IP address, and mount points. Useful for troubleshooting and checking resource usage.

**mount**
Manually mounts or remounts the shared directory. Usually not needed as it's done automatically, but helpful if the mount gets disconnected.

**delete**
Permanently removes the instance and all its data. Asks for confirmation before proceeding. This operation cannot be undone.

## Configuration

### Instance Settings

<!-- markdownlint-disable MD013 -->

- **Name**: `hw-dev`
- **OS**: Ubuntu 24.04 LTS
- **CPUs**: 50% of host CPUs (minimum 2)
- **RAM**: 50% of host RAM (minimum 2GB)
- **Disk**: 30GB
- **Shared Directory**: `~/Multipass` (host) → `~/host` (guest)

<!-- markdownlint-enable MD013 -->

### Modifying Configuration

Edit the variables at the top of `multipass.sh`:

```bash
INSTANCE_NAME="hw-dev"           # Change instance name
UBUNTU_VERSION="24.04"           # Change Ubuntu version
SHARED_HOST_DIR="$HOME/Multipass" # Change shared directory
```

## X11 Forwarding

### macOS Setup

1. Install XQuartz: `brew install --cask xquartz`
2. Log out and log back in
3. Open XQuartz preferences:
   - Go to Security tab
   - Enable "Allow connections from network clients"
4. Restart XQuartz

### Testing X11

```bash
# From your host
./multipass.sh shell

# Inside the instance, test with a simple X11 app
xcalc

# Or test with xeyes
xeyes
```

If the GUI application appears on your host screen, X11 forwarding is working!

## Shared Directory

Files in `~/Multipass` on your host are automatically accessible at `~/host` inside the instance.

```bash
# On your host
echo "Hello from host" > ~/Multipass/test.txt

# Inside the instance
cat ~/host/test.txt  # Shows: Hello from host
```

## Pre-installed Packages

The instance comes with these packages pre-installed via cloud-init:

<!-- markdownlint-disable MD013 -->

- **X11 Support**: xauth, xorg, x11-apps, x11-xserver-utils
- **Development**: build-essential, git, curl, wget, vim
- **Utilities**: htop, tree, jq, unzip

<!-- markdownlint-enable MD013 -->

### Adding More Packages

Edit `cloud-init.yaml` and add packages to the `packages` list:

```yaml
packages:
  - your-package-here
```

Note: Changes to `cloud-init.yaml` only apply to new instances.

## Troubleshooting

### Multipass not found

```bash
# Install Multipass
brew install multipass  # macOS
snap install multipass  # Linux
```

### X11 not working on macOS

<!-- markdownlint-disable MD013 -->

1. Ensure XQuartz is installed and running
2. Check XQuartz Security settings: "Allow connections from network clients" must be enabled
3. Log out and log back in after installing XQuartz
4. Test with: `multipass exec hw-dev -- xcalc`

<!-- markdownlint-enable MD013 -->

### Instance won't start

```bash
# Check instance status
./multipass.sh status

# Try restarting multipass daemon
sudo pkill multipassd

# If issues persist, delete and recreate
./multipass.sh delete
./multipass.sh create
```

### Shared directory not mounted

```bash
# Manually mount the shared directory
./multipass.sh mount
```

### Resources too low

If you need more resources, edit `multipass.sh` and modify the resource calculation:

```bash
# Change from 50% to 75%
INSTANCE_CPUS=$(( TOTAL_CPUS * 3 / 4 ))
INSTANCE_RAM_GB=$(( TOTAL_RAM_GB * 3 / 4 ))
```

Then delete and recreate the instance.

## Common Workflows

### Development Workflow

```bash
# Morning: Start your instance
./multipass.sh start

# Open a shell
./multipass.sh shell

# Inside the instance, your files are accessible at ~/host
cd ~/host
# Do your work...

# Evening: Stop the instance to free resources
./multipass.sh stop
```

### Running GUI Applications

```bash
# Ensure XQuartz is running (macOS)
./multipass.sh shell

# Inside the instance, launch any GUI app
xcalc              # Calculator (for testing)
xeyes              # Eyes that follow cursor
gedit              # Text editor
firefox            # If you install it: apt install firefox
```

### Sharing Files Between Host and Instance

```bash
# On your host machine
echo "Some data" > ~/Multipass/myfile.txt
cd ~/Multipass
git clone https://github.com/user/repo.git

# In the instance shell
cat ~/host/myfile.txt
cd ~/host/repo
./build.sh
```

### Testing the Setup

```bash
# 1. Create and start the instance
./multipass.sh create

# 2. Check it's running
./multipass.sh status

# 3. Test X11 (should open calculator window)
multipass exec hw-dev -- xcalc

# 4. Test shared directory
echo "test" > ~/Multipass/test.txt
./multipass.sh shell
# Inside: cat ~/host/test.txt
```

### Resetting the Instance

```bash
# If something goes wrong, delete and recreate
./multipass.sh delete
./multipass.sh create
```

## How It Works

### Resource Detection

The script automatically detects your system resources:

<!-- markdownlint-disable MD013 -->

- **macOS**: Uses `sysctl` to read CPU count and memory size
- **Linux**: Uses `nproc` and `/proc/meminfo`
- **Allocation**: Assigns 50% of detected resources (minimum 2 CPUs, 2GB RAM)

<!-- markdownlint-enable MD013 -->

### Instance Lifecycle

1. **Launch**: Multipass downloads Ubuntu 24.04 image (first time only) and creates VM
2. **Cloud-init**: Runs `cloud-init.yaml` to install packages and configure SSH
3. **Mount**: Attaches `~/Multipass` as a network share to `~/host` in the instance
4. **X11**: SSH daemon is configured for X11 forwarding, allowing GUI apps to display on host

### What Gets Installed

The `cloud-init.yaml` file specifies packages installed during instance creation:

<!-- markdownlint-disable MD013 -->

- **X11 Stack**: xauth, xorg, x11-apps for GUI support
- **Dev Tools**: gcc, make, git, vim for development
- **Utilities**: htop (process monitor), tree (directory visualization), jq (JSON processor)

<!-- markdownlint-enable MD013 -->

Changes to `cloud-init.yaml` only affect newly created instances. Existing instances won't see the changes unless deleted and recreated.

## Reproducing on Another Machine

<!-- markdownlint-disable MD013 -->

1. Clone this repository: `git clone https://github.com/YOUR_USERNAME/multipass.git`
2. Ensure Multipass is installed
3. Run `chmod +x multipass.sh`
4. Run `./multipass.sh create`

<!-- markdownlint-enable MD013 -->

That's it! The script automatically detects the new machine's resources and creates an appropriately sized instance.

## Tips

<!-- markdownlint-disable MD013 -->

- **Suspend vs Stop**: Use `./multipass.sh stop` to cleanly shut down. Multipass also supports suspend for faster resume.
- **Multiple Instances**: To create additional instances, copy this directory and change `INSTANCE_NAME` in the script.
- **SSH Access**: You can SSH directly with `multipass shell hw-dev` or get SSH config with `multipass info hw-dev`.
- **Resource Monitoring**: Inside the instance, use `htop` to monitor resource usage.

<!-- markdownlint-enable MD013 -->

## Additional Multipass Commands

```bash
# List all instances
multipass list

# Get detailed info
multipass info hw-dev

# Execute command without entering shell
multipass exec hw-dev -- <command>

# Transfer files
multipass transfer host-file hw-dev:/path/in/instance
multipass transfer hw-dev:/path/in/instance host-file
```

## License

This configuration is provided as-is for personal and educational use.
