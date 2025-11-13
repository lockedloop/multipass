#!/bin/bash
# Multipass Instance Management Script
# Manages the hw-dev Multipass instance with X11 forwarding and shared directory

set -e

# Configuration
INSTANCE_NAME="hw-dev"
UBUNTU_VERSION="24.04"
SHARED_HOST_DIR="$HOME/Multipass"
SHARED_GUEST_DIR="host"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLOUD_INIT_FILE="$SCRIPT_DIR/cloud-init.yaml"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if multipass is installed
check_multipass() {
    if ! command -v multipass &> /dev/null; then
        print_error "Multipass is not installed!"
        echo "Please install Multipass from: https://multipass.run/"
        exit 1
    fi
}

# Detect host resources
get_host_resources() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        TOTAL_CPUS=$(sysctl -n hw.ncpu)
        TOTAL_RAM_GB=$(( $(sysctl -n hw.memsize) / 1024 / 1024 / 1024 ))
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        # Linux
        TOTAL_CPUS=$(nproc)
        TOTAL_RAM_GB=$(( $(grep MemTotal /proc/meminfo | awk '{print $2}') / 1024 / 1024 ))
    else
        print_warning "Unknown OS, using default values"
        TOTAL_CPUS=2
        TOTAL_RAM_GB=4
    fi

    # Use 50% of resources, with minimums
    INSTANCE_CPUS=$(( TOTAL_CPUS / 2 ))
    INSTANCE_CPUS=$(( INSTANCE_CPUS < 2 ? 2 : INSTANCE_CPUS ))

    INSTANCE_RAM_GB=$(( TOTAL_RAM_GB / 2 ))
    INSTANCE_RAM_GB=$(( INSTANCE_RAM_GB < 2 ? 2 : INSTANCE_RAM_GB ))

    # Disk size (30GB default)
    INSTANCE_DISK="30G"
}

# Check if instance exists
instance_exists() {
    multipass list | grep -q "^$INSTANCE_NAME"
}

# Get instance state
get_instance_state() {
    if instance_exists; then
        multipass list | grep "^$INSTANCE_NAME" | awk '{print $2}'
    else
        echo "nonexistent"
    fi
}

# Create shared directory if it doesn't exist
ensure_shared_dir() {
    if [ ! -d "$SHARED_HOST_DIR" ]; then
        print_info "Creating shared directory: $SHARED_HOST_DIR"
        mkdir -p "$SHARED_HOST_DIR"
    fi
}

# Create new instance
create_instance() {
    print_info "Detecting host resources..."
    get_host_resources

    print_info "Host resources detected:"
    echo "  CPUs: $TOTAL_CPUS (allocating $INSTANCE_CPUS to instance)"
    echo "  RAM: ${TOTAL_RAM_GB}GB (allocating ${INSTANCE_RAM_GB}GB to instance)"
    echo "  Disk: $INSTANCE_DISK"
    echo ""

    if instance_exists; then
        print_warning "Instance '$INSTANCE_NAME' already exists!"
        STATE=$(get_instance_state)
        if [ "$STATE" == "Running" ]; then
            print_info "Instance is already running."
        else
            print_info "Starting existing instance..."
            start_instance
        fi
        return
    fi

    ensure_shared_dir

    print_info "Creating instance '$INSTANCE_NAME' with Ubuntu $UBUNTU_VERSION..."

    if [ -f "$CLOUD_INIT_FILE" ]; then
        print_info "Using cloud-init configuration..."
        multipass launch "$UBUNTU_VERSION" \
            --name "$INSTANCE_NAME" \
            --cpus "$INSTANCE_CPUS" \
            --memory "${INSTANCE_RAM_GB}G" \
            --disk "$INSTANCE_DISK" \
            --cloud-init "$CLOUD_INIT_FILE"
    else
        print_warning "cloud-init.yaml not found, creating instance without it..."
        multipass launch "$UBUNTU_VERSION" \
            --name "$INSTANCE_NAME" \
            --cpus "$INSTANCE_CPUS" \
            --memory "${INSTANCE_RAM_GB}G" \
            --disk "$INSTANCE_DISK"
    fi

    print_success "Instance created successfully!"

    # Mount shared directory
    mount_shared_dir

    # Display connection info
    show_info
}

# Mount shared directory
mount_shared_dir() {
    if ! instance_exists; then
        print_error "Instance does not exist!"
        return 1
    fi

    ensure_shared_dir

    print_info "Mounting shared directory..."
    if multipass info "$INSTANCE_NAME" | grep -q "$SHARED_HOST_DIR"; then
        print_info "Shared directory already mounted."
    else
        multipass mount "$SHARED_HOST_DIR" "$INSTANCE_NAME:$SHARED_GUEST_DIR"
        print_success "Shared directory mounted at ~/$SHARED_GUEST_DIR"
    fi
}

# Start instance
start_instance() {
    if ! instance_exists; then
        print_error "Instance '$INSTANCE_NAME' does not exist. Create it first with: $0 create"
        exit 1
    fi

    STATE=$(get_instance_state)

    if [ "$STATE" == "Running" ]; then
        print_info "Instance is already running."
        return
    fi

    print_info "Starting instance '$INSTANCE_NAME'..."
    multipass start "$INSTANCE_NAME"
    print_success "Instance started successfully!"

    # Ensure shared directory is mounted
    mount_shared_dir

    show_info
}

# Stop instance
stop_instance() {
    if ! instance_exists; then
        print_error "Instance '$INSTANCE_NAME' does not exist."
        exit 1
    fi

    STATE=$(get_instance_state)

    if [ "$STATE" == "Stopped" ]; then
        print_info "Instance is already stopped."
        return
    fi

    print_info "Stopping instance '$INSTANCE_NAME'..."
    multipass stop "$INSTANCE_NAME"
    print_success "Instance stopped successfully!"
}

# Delete instance
delete_instance() {
    if ! instance_exists; then
        print_warning "Instance '$INSTANCE_NAME' does not exist."
        return
    fi

    print_warning "This will permanently delete the instance '$INSTANCE_NAME'."
    read -p "Are you sure? (yes/no): " -r
    echo

    if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        print_info "Deletion cancelled."
        return
    fi

    print_info "Deleting instance '$INSTANCE_NAME'..."
    multipass delete "$INSTANCE_NAME"
    multipass purge
    print_success "Instance deleted successfully!"
}

# Open shell
open_shell() {
    if ! instance_exists; then
        print_error "Instance '$INSTANCE_NAME' does not exist. Create it first with: $0 create"
        exit 1
    fi

    STATE=$(get_instance_state)

    if [ "$STATE" != "Running" ]; then
        print_info "Instance is not running. Starting it now..."
        start_instance
    fi

    print_info "Opening shell in '$INSTANCE_NAME'..."
    print_info "Note: X11 forwarding is configured. Apps will display on your host."
    echo ""
    multipass shell "$INSTANCE_NAME"
}

# Show instance status and info
show_status() {
    if ! instance_exists; then
        print_warning "Instance '$INSTANCE_NAME' does not exist."
        echo "Create it with: $0 create"
        return
    fi

    print_info "Instance status:"
    echo ""
    multipass list | grep -E "^Name|^$INSTANCE_NAME"
    echo ""

    STATE=$(get_instance_state)
    if [ "$STATE" == "Running" ]; then
        print_info "Detailed information:"
        multipass info "$INSTANCE_NAME"
    fi
}

# Show connection and usage information
show_info() {
    echo ""
    print_success "Instance is ready!"
    echo ""
    echo "Quick start:"
    echo "  Shell access:    $0 shell"
    echo "  Stop instance:   $0 stop"
    echo "  Instance status: $0 status"
    echo ""
    echo "X11 Forwarding:"
    echo "  On macOS: Install XQuartz (https://www.xquartz.org/)"
    echo "  Test with: multipass exec $INSTANCE_NAME -- xcalc"
    echo ""
    echo "Shared Directory:"
    echo "  Host:  $SHARED_HOST_DIR"
    echo "  Guest: ~/$SHARED_GUEST_DIR"
    echo ""
}

# Main command handler
main() {
    check_multipass

    case "${1:-}" in
        create)
            create_instance
            ;;
        start)
            start_instance
            ;;
        stop)
            stop_instance
            ;;
        delete|destroy)
            delete_instance
            ;;
        shell|ssh)
            open_shell
            ;;
        status|info)
            show_status
            ;;
        mount)
            mount_shared_dir
            ;;
        help|--help|-h)
            echo "Multipass Instance Management Script"
            echo ""
            echo "Usage: $0 <command>"
            echo ""
            echo "Commands:"
            echo "  create   - Create new instance (or start if exists)"
            echo "  start    - Start existing instance"
            echo "  stop     - Stop running instance"
            echo "  shell    - Open shell in instance"
            echo "  status   - Show instance status"
            echo "  mount    - Mount shared directory"
            echo "  delete   - Delete instance permanently"
            echo "  help     - Show this help message"
            echo ""
            echo "Instance: $INSTANCE_NAME"
            echo "Shared:   $SHARED_HOST_DIR <-> ~/$SHARED_GUEST_DIR"
            ;;
        "")
            # No command - intelligent default behavior
            if ! instance_exists; then
                print_info "No instance found. Creating new instance..."
                create_instance
            else
                STATE=$(get_instance_state)
                if [ "$STATE" == "Running" ]; then
                    print_info "Instance is already running."
                    show_info
                else
                    print_info "Instance exists but is not running. Starting..."
                    start_instance
                fi
            fi
            ;;
        *)
            print_error "Unknown command: $1"
            echo "Run '$0 help' for usage information."
            exit 1
            ;;
    esac
}

main "$@"
