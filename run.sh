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

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$SCRIPT_DIR"

print_info "CSPC LiDAR Launch Script"
print_info "Workspace: $WORKSPACE_DIR"

if [ -z "$ROS_DISTRO" ]; then
    print_warning "ROS2 environment not set, trying to load automatically..."
    if [ -f "/opt/ros/humble/setup.bash" ]; then
        print_info "Loading ROS2 Humble..."
        source /opt/ros/humble/setup.bash
    elif [ -f "/opt/ros/foxy/setup.bash" ]; then
        print_info "Loading ROS2 Foxy..."
        source /opt/ros/foxy/setup.bash
    else
        print_error "ROS2 installation not found"
        exit 1
    fi
fi

print_success "ROS2 environment loaded: $ROS_DISTRO"

cd "$WORKSPACE_DIR"

if [ ! -d "install" ]; then
    print_warning "Project not built, starting build..."
    if [ -f "build.sh" ]; then
        print_info "Building with build.sh..."
        bash build.sh
    else
        print_info "Building with colcon..."
        colcon build --cmake-args -DCMAKE_BUILD_TYPE=Release
    fi
    
    if [ $? -ne 0 ]; then
        print_error "Build failed!"
        exit 1
    fi
    print_success "Build completed"
fi

print_info "Loading workspace environment..."
source install/setup.bash

check_serial_device() {
    local device=$1
    if [ -e "$device" ]; then
        if [ -r "$device" ] && [ -w "$device" ]; then
            print_success "Serial device $device permissions OK"
            return 0
        else
            print_warning "Serial device $device permission denied"
            print_info "Try adding user to dialout group..."
            sudo usermod -a -G dialout $USER
            print_warning "Please re-login or run: newgrp dialout"
            return 1
        fi
    else
        print_warning "Serial device $device not found"
        return 1
    fi
}

SERIAL_DEVICE="/dev/ttyUSB0"
if [ ! -z "$1" ]; then
    SERIAL_DEVICE="$1"
fi

print_info "Checking serial device: $SERIAL_DEVICE"
check_serial_device "$SERIAL_DEVICE"

PARAMS_FILE="$WORKSPACE_DIR/params/m1ct_d2.yaml"
if [ ! -f "$PARAMS_FILE" ]; then
    print_warning "Parameters file not found: $PARAMS_FILE"
    PARAMS_FILE=""
fi

print_info "Select launch mode:"
echo "1) Direct node launch"
echo "2) Launch with launch file"
echo "3) Launch node with topic info"
echo "4) Launch with rviz visualization"
echo "5) Launch with TF and rviz (recommended)"
read -p "Select (1-5): " choice

case $choice in
    1)
        print_info "Launching cspc_lidar node directly..."
        if [ ! -z "$PARAMS_FILE" ]; then
            ros2 run cspc_lidar cspc_lidar --ros-args --params-file "$PARAMS_FILE"
        else
            ros2 run cspc_lidar cspc_lidar
        fi
        ;;
    2)
        print_info "Launching with launch file..."
        if [ -f "$WORKSPACE_DIR/launch/lidar_launch.py" ]; then
            if [ ! -z "$PARAMS_FILE" ]; then
                ros2 launch cspc_lidar lidar_launch.py params_file:="$PARAMS_FILE"
            else
                ros2 launch cspc_lidar lidar_launch.py
            fi
        else
            print_error "Launch file not found"
            exit 1
        fi
        ;;
    3)
        print_info "Launching node with topic info..."
        if [ ! -z "$PARAMS_FILE" ]; then
            ros2 run cspc_lidar cspc_lidar --ros-args --params-file "$PARAMS_FILE" &
        else
            ros2 run cspc_lidar cspc_lidar &
        fi
        NODE_PID=$!
        
        sleep 3
        
        print_info "LiDAR node started, PID: $NODE_PID"
        print_info "Topic info:"
        ros2 topic list | grep -E "(scan|laser)"
        
        print_info "Press Ctrl+C to stop..."
        wait $NODE_PID
        ;;
    4)
        print_info "deprecated"
        exit 1
        ;;
    5)
        print_info "Launching with TF and rviz (recommended)..."
        if [ -f "$WORKSPACE_DIR/launch/lidar_with_tf.launch.py" ]; then
            if [ ! -z "$PARAMS_FILE" ]; then
                ros2 launch cspc_lidar lidar_with_tf.launch.py params_file:="$PARAMS_FILE" &
            else
                ros2 launch cspc_lidar lidar_with_tf.launch.py &
            fi
            LAUNCH_PID=$!
            
            sleep 3
            
            print_info "Starting rviz with LiDAR configuration..."
            rviz2 -d "$WORKSPACE_DIR/rviz/simple_lidar.rviz" &
            RVIZ_PID=$!
            
            print_success "LiDAR node with TF and rviz started"
            print_info "Launch PID: $LAUNCH_PID"
            print_info "rviz PID: $RVIZ_PID"
            print_info "Fixed frame: map"
            print_info "LaserScan topic: /scan"
            print_info "Press Ctrl+C to stop all processes..."
            
            cleanup() {
                print_info "Stopping processes..."
                kill $LAUNCH_PID 2>/dev/null || true
                kill $RVIZ_PID 2>/dev/null || true
                exit 0
            }
            
            trap cleanup SIGINT SIGTERM
            
            wait
        else
            print_error "Launch file not found: lidar_with_tf.launch.py"
            exit 1
        fi
        ;;
    *)
        print_error "Invalid selection"
        exit 1
        ;;
esac

print_success "Script execution completed"