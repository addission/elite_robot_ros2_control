#!/bin/bash
# ====================================================================================
# ==      艾利特 CS625 机器人与视觉系统 - 统一启动脚本 (v9 - 补全TCP服务器版)       ==
# ====================================================================================

echo "--- [步骤 1/5] 正在自动清理所有旧的ROS及相关进程..."
# 清理所有我们自定义的节点
pkill -f "ros2 run tcp_bridge robot_commander"
pkill -f "ros2 run tcp_bridge pose_to_tf_broadcaster"
pkill -f "ros2 run tcp_bridge pose_sender_node"
pkill -f "ros2 run tcp_bridge tcp_server"             # [修正] 清理真正的视觉服务器
pkill -f "ros2 run vision_bridge tcp_pose_receiver"   # [修正] 清理废弃的C++节点

# 清理机器人驱动相关的进程
killall -q -w -9 eli_ros2_control_node rviz2 spawner controller_stopper_node robot_state_publisher eli_components_loader 2>/dev/null

# 重置ROS 2守护进程
ros2 daemon stop > /dev/null 2>&1
ros2 daemon start > /dev/null 2>&1
echo "--- 清理完成。等待系统资源释放..."
sleep 2

# --- 分割线 ---

echo ""
echo "--- [步骤 2/5] 正在加载ROS2工作空间环境..."
source /opt/ros/jazzy/setup.bash
source ~/elite_ros_ws/install/setup.bash
echo "--- 环境加载成功！"
echo ""

# --- 分割线 ---
echo "--- [步骤 3/5] 正在后台启动机器人通信与视觉节点..."

# 在每个新终端的 bash 命令中，首先 source 环境，然后再执行 ros2 命令

# ▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼
# ★★★★★★★★★★★★★★★★★★★ 核心修正：添加 TCP Server 启动项 ★★★★★★★★★★★★★★★★★★★
# ▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼

# 0. 在新终端中启动 TCP Server (监听端口 9999, 用于接收外部视觉或控制指令)
gnome-terminal --title="[TCP Server] From Vision (Port 9999)" -- bash -c "\
echo '--- 加载环境中...'; \
source /opt/ros/jazzy/setup.bash; \
source ~/elite_ros_ws/install/setup.bash; \
echo '--- 环境加载完毕，启动TCP服务监听节点(端口:9999)...'; \
ros2 run tcp_bridge tcp_server; \
exec bash" &

# 1. 在新终端中启动 Robot Commander (连接机器人硬件, 端口 60000)
gnome-terminal --title="[Robot Commander] To Robot (Port 60000)" -- bash -c "\
echo '--- 加载环境中...'; \
source /opt/ros/jazzy/setup.bash; \
source ~/elite_ros_ws/install/setup.bash; \
echo '--- 环境加载完毕，启动机器人指令节点...'; \
ros2 run tcp_bridge robot_commander; \
exec bash" &

# 2. 在新终端中启动 Pose to TF Broadcaster (用于RViz可视化)
gnome-terminal --title="[TF Broadcaster]" -- bash -c "\
echo '--- 加载环境中...'; \
source /opt/ros/jazzy/setup.bash; \
source ~/elite_ros_ws/install/setup.bash; \
echo '--- 环境加载完毕，启动 Pose-to-TF 广播器...'; \
ros2 run tcp_bridge pose_to_tf_broadcaster; \
exec bash" &

# 3. 在新终端中启动 Pose Sender (用于手动测试, 发布 /target_pose)
gnome-terminal --title="[Pose Sender] Test Node" -- bash -c "\
echo '--- 加载环境中...'; \
source /opt/ros/jazzy/setup.bash; \
source ~/elite_ros_ws/install/setup.bash; \
echo '--- 环境加载完毕，启动位姿发送测试节点...'; \
ros2 run tcp_bridge pose_sender_node; \
exec bash" &

echo "--- 4个核心节点已在新的终端窗口中启动。"
echo ""


# --- 分割线 ---

echo "--- [步骤 4/5] 正在启动机器人主驱动与RViz..."
echo "--- 等待5秒，确保核心节点已准备就绪..."
sleep 5
echo "--- 使用的驱动参数:"
echo "    - 机器人IP: 192.168.1.200"
echo "    - 机器人型号: cs625"
echo ""

# 启动机器人驱动和RViz (这会占用当前终端)
ros2 launch eli_cs_robot_driver elite_control.launch.py robot_ip:=192.168.1.200 cs_type:=cs625


# --- 脚本执行结束 ---

echo ""
echo "--- [步骤 5/5] 主启动脚本已执行完毕。"
read -p "--- 按下 [Enter] 键即可关闭此主终端窗口。"

