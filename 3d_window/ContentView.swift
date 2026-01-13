import SwiftUI
import AppKit
import SceneKit

struct ContentView: View {
    
    // ==========================================
    // 調整用パラメータ
    // ==========================================
    struct Config {
        static let cz: Float = 0.8            // 画面から目までの仮想距離（小さいほど広角）
        static let moveScaleX: Float = 1.3    // 横方向の覗き込み強度（大きいほど過敏に動く）
        static let moveScaleY: Float = 0.8    // 縦方向の覗き込み強度
        static let lerpFactor: Float = 0.4    // 滑らかさ（0.1でヌルヌル、0.5でキビキビ）
        
        static let worldScale: Float = 1.5    // オブジェクト全体の大きさ
        static let worldDepth: Float = -0.5   // オブジェクトの奥行き位置（0で画面表面）
        static let worldOffsetY: Float = -0.1 // オブジェクトの上下位置調整
        
        static let near: Float = 0.05         // クリッピング手前
        static let far: Float = 10.0          // クリッピング奥
        static let baseHeight: Float = 0.6    // 仮想ウィンドウの基準高さ
    }

    // --- 内部保持用 ---
    @State private var smoothCX: Float = 0
    @State private var smoothCY: Float = 0

    // =========================
    // SceneKit
    // =========================
    private let scene: SCNScene = {
        let scene = SCNScene(named: "scene.scn")!
        let worldNode = SCNNode()
        worldNode.name = "WorldWrapper"

        for node in scene.rootNode.childNodes {
            if node.camera == nil && node.light == nil {
                worldNode.addChildNode(node)
            }
        }

        // --- Configの値を使用 ---
        worldNode.scale = SCNVector3(Config.worldScale, Config.worldScale, Config.worldScale)
        worldNode.position.z = CGFloat(Config.worldDepth)
        worldNode.position.y = CGFloat(Config.worldOffsetY)
        
        scene.rootNode.addChildNode(worldNode)
        scene.background.contents = NSColor(
            red: 0.5,//0.0,
            green: 0.5,//0.8,
            blue: 0.5,//0.0,
            alpha: 1.0//0.9
        )

        // Lighting
        scene.lightingEnvironment.intensity = 0.1
        let keyLightNode = SCNNode()
        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.intensity = 200
        keyLightNode.light = keyLight
        keyLightNode.name = "keyLight"

        let ambientNode = SCNNode()
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 200
        ambientNode.light = ambient

        scene.rootNode.addChildNode(ambientNode)
        scene.rootNode.addChildNode(keyLightNode)

        return scene
    }()

    private let cameraNode: SCNNode = {
        let node = SCNNode()
        let camera = SCNCamera()
        camera.zNear = Double(Config.near)
        camera.zFar = Double(Config.far)
        node.camera = camera
        return node
    }()

    private let detector = FaceDetector()

    init() {
        scene.rootNode.addChildNode(cameraNode)
        if let keyLightNode = scene.rootNode.childNode(withName: "keyLight", recursively: false) {
            keyLightNode.eulerAngles = SCNVector3(-0.3, -0.3, 0)
        }
        cameraNode.constraints = []
        cameraNode.eulerAngles = SCNVector3(0, 0, 0)
    }

    // =========================
    // View
    // =========================
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                SceneView(
                    scene: scene,
                    pointOfView: cameraNode,
                    options: []
                )
                
                Group {
                    // 横線
                    Rectangle()
                        .fill(Color.black.opacity(0.5))
                        .frame(height: 1) // 厚み1ピクセル
                        .frame(maxWidth: .infinity)
                    
                    // 縦線
                    Rectangle()
                        .fill(Color.black.opacity(0.5))
                        .frame(width: 1) // 幅1ピクセル
                        .frame(maxHeight: .infinity)
                }

                CameraPreview(
                    detector: detector,
                    onFaceValues: { nx, ny, _ in
                        updateCamera(nx: nx, ny: ny, windowSize: geometry.size)
                    }
                )
                .opacity(0.0)
            }
        }
    }

    // =========================
    // Camera control + off-axis
    // =========================
    private func updateCamera(nx: CGFloat, ny: CGFloat, windowSize: CGSize) {
        let aspect = Float(windowSize.width / windowSize.height)
        let screenHeight = Config.baseHeight
        let screenWidth = Config.baseHeight * aspect

        // ターゲット座標の計算
        let targetCX = -Float(nx) * screenWidth * 0.5 * Config.moveScaleX
        let targetCY = Float(ny) * screenHeight * 0.5 * Config.moveScaleY

        // 線形補間 (Lerp)
        let newCX = smoothCX + (targetCX - smoothCX) * Config.lerpFactor
        let newCY = smoothCY + (targetCY - smoothCY) * Config.lerpFactor

        DispatchQueue.main.async {
            self.smoothCX = newCX
            self.smoothCY = newCY
        }

        cameraNode.position = SCNVector3(newCX, newCY, Config.cz)
        
        // Off-axis 計算
        let distance = Config.cz
        let ratio = Config.near / distance
        
        let left   = (-screenWidth / 2 - newCX) * ratio
        let right  = (screenWidth / 2 - newCX) * ratio
        let bottom = (-screenHeight / 2 - newCY) * ratio
        let top    = (screenHeight / 2 - newCY) * ratio

        cameraNode.camera?.projectionTransform = makeOffAxisProjection(
            left: left, right: right, bottom: bottom, top: top,
            near: Config.near, far: Config.far
        )
    }

    private func makeOffAxisProjection(
        left: Float, right: Float, bottom: Float, top: Float, near: Float, far: Float
    ) -> SCNMatrix4 {
        let m11 = 2.0 * near / (right - left)
        let m22 = 2.0 * near / (top - bottom)
        let m31 = (right + left) / (right - left)
        let m32 = (top + bottom) / (top - bottom)
        let m33 = -(far + near) / (far - near)
        let m43 = -(2.0 * far * near) / (far - near)
        
        return SCNMatrix4(
            m11: CGFloat(m11), m12: 0, m13: 0, m14: 0,
            m21: 0, m22: CGFloat(m22), m23: 0, m24: 0,
            m31: CGFloat(m31), m32: CGFloat(m32), m33: CGFloat(m33), m34: -1,
            m41: 0, m42: 0, m43: CGFloat(m43), m44: 0
        )
    }
}
