# 文件路径: /home/yff/elite_ros_ws/src/tcp_bridge/tcp_bridge/pose_to_tf_broadcaster.py
# 功能: 订阅/target_pose, 持续广播动态TF

import rclpy
from rclpy.node import Node
from geometry_msgs.msg import PoseStamped, TransformStamped
from tf2_ros import TransformBroadcaster  # 注意！是动态的

class PoseToTFBroadcaster(Node):
    def __init__(self):
        super().__init__('pose_to_tf_broadcaster')
        
        self.tf_broadcaster = TransformBroadcaster(self) # 动态广播器
        
        self.subscription = self.create_subscription(
            PoseStamped,
            '/target_pose',
            self.pose_callback,
            10)
        
        self.target_transforms = {}
        self.broadcast_timer = self.create_timer(0.05, self.broadcast_timer_callback) # 20Hz定时器

        self.get_logger().info('Dynamic Pose to TF broadcaster has started.')

    def pose_callback(self, msg: PoseStamped):
        pose_name = msg.header.frame_id.lower()
        if not pose_name:
            self.get_logger().warn('Received pose without frame_id, ignoring.')
            return

        t = TransformStamped()
        t.header.frame_id = 'world' # 父坐标系
        t.child_frame_id = f"target_pose_{pose_name}"

        t.transform.translation.x = msg.pose.position.x
        t.transform.translation.y = msg.pose.position.y
        t.transform.translation.z = msg.pose.position.z
        t.transform.rotation = msg.pose.orientation
        
        self.target_transforms[pose_name] = t
        self.get_logger().info(f"Updated/Created transform for '{t.child_frame_id}'")

    def broadcast_timer_callback(self):
        if not self.target_transforms:
            return
            
        now = self.get_clock().now().to_msg()
        for pose_name, transform in self.target_transforms.items():
            transform.header.stamp = now
            self.tf_broadcaster.sendTransform(transform)

def main(args=None):
    rclpy.init(args=args)
    node = PoseToTFBroadcaster()
    try:
        rclpy.spin(node)
    finally:
        node.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()

