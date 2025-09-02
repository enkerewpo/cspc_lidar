#!/bin/bash

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_info "Building CSPC LiDAR project..."

if [ -z "$ROS_DISTRO" ]; then
    print_info "Loading ROS2 environment..."
    if [ -f "/opt/ros/humble/setup.bash" ]; then
        source /opt/ros/humble/setup.bash
    elif [ -f "/opt/ros/foxy/setup.bash" ]; then
        source /opt/ros/foxy/setup.bash
    else
        print_error "ROS2 installation not found"
        exit 1
    fi
fi

print_info "ROS2 version: $ROS_DISTRO"

if [ "$1" = "clean" ]; then
    print_info "Cleaning build files..."
    rm -rf build/ install/ log/
    print_success "Clean completed"
fi

print_info "Building project..."
colcon build --cmake-args -DCMAKE_BUILD_TYPE=Release

if [ $? -eq 0 ]; then
    print_success "Build completed successfully!"
    print_info "Executable location: install/cspc_lidar/lib/cspc_lidar/cspc_lidar"
    print_info "Run the following to load environment:"
    echo "source install/setup.bash"
    print_info "Then run launch script:"
    echo "./run.sh"
else
    print_error "Build failed!"
    exit 1
fi