//
//  CameraPreview.swift
//  3d_window
//
//  Created by Junya Tashiro on 2026/01/11.
//

import SwiftUI
import AVFoundation
import Vision

struct CameraPreview: NSViewRepresentable {

    let detector: FaceDetector
    
    var onFaceValues: ((CGFloat, CGFloat, CGFloat) -> Void)?

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true

        // ===== カメラプレビュー =====
        let previewLayer = AVCaptureVideoPreviewLayer(session: detector.session)
        previewLayer.videoGravity = AVLayerVideoGravity.resizeAspectFill
        previewLayer.frame = view.bounds
        previewLayer.autoresizingMask = [
            .layerWidthSizable,
            .layerHeightSizable
        ]

        view.layer?.addSublayer(previewLayer)

        // ===== 顔枠レイヤ =====
        let overlayLayer = CALayer()
        overlayLayer.frame = view.bounds
        overlayLayer.autoresizingMask = [
            .layerWidthSizable,
            .layerHeightSizable
        ]
        previewLayer.addSublayer(overlayLayer)
        
        detector.onFacesDetected = { faces in
            guard let face = faces.first else { return }

            let cx = face.boundingBox.midX
            let cy = face.boundingBox.midY
            let area = face.boundingBox.width * face.boundingBox.height

            // 正規化 (-1 ~ +1)
            let nx = (cx - 0.5) * 2.0
            let ny = (cy - 0.5) * 2.0

            self.onFaceValues?(nx, ny, area)
        }

        detector.start()
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    // Vision（正規化座標）→ View 座標
    private func convert(rect: CGRect, to bounds: CGRect) -> CGRect {
        let x = rect.origin.x * bounds.width
        let y = (1 - rect.origin.y - rect.height) * bounds.height
        let w = rect.width * bounds.width
        let h = rect.height * bounds.height
        return CGRect(x: x, y: y, width: w, height: h)
    }
}
