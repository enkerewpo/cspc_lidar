#!/usr/bin/env python3

from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch_ros.actions import Node
from launch.actions import DeclareLaunchArgument
from launch.substitutions import LaunchConfiguration
import os


def generate_launch_description():
    share_dir = get_package_share_directory('cspc_lidar')
    parameter_file = LaunchConfiguration('params_file')
    
    # 默认参数文件
    default_params_file = os.path.join(share_dir, 'params', 'm1ct_d2.yaml')
    
    # 声明启动参数
    params_declare = DeclareLaunchArgument(
        'params_file',
        default_value=default_params_file,
        description='Path to the ROS2 parameters file to use.'
    )
    
    # LiDAR节点
    lidar_node = Node(
        package='cspc_lidar',
        executable='cspc_lidar',
        name='cspc_lidar',
        output='screen',
        parameters=[parameter_file],
        namespace='/'
    )
    
    # 静态TF发布器 - 从map到laser_frame
    static_tf_node = Node(
        package='tf2_ros',
        executable='static_transform_publisher',
        name='static_transform_publisher',
        arguments=['0', '0', '0', '0', '0', '0', 'map', 'laser_frame'],
        output='screen'
    )
    
    return LaunchDescription([
        params_declare,
        lidar_node,
        static_tf_node,
    ])
