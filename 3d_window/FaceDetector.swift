//
//  FaceDetector.swift
//  3d_window
//
//  Created by Junya Tashiro on 2026/01/11.
//

import Vision
import AVFoundation

final class FaceDetector: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {

    // private を外す（重要）
    let session = AVCaptureSession()

    var onFacesDetected: (([VNFaceObservation]) -> Void)?

    func start() {
        session.sessionPreset = .high

        guard
            let device = AVCaptureDevice.default(for: .video),
            let input = try? AVCaptureDeviceInput(device: device)
        else { return }

        if session.inputs.isEmpty {
            session.addInput(input)
        }

        let output = AVCaptureVideoDataOutput()
        output.setSampleBufferDelegate(
            self,
            queue: DispatchQueue(label: "videoQueue")
        )

        if session.outputs.isEmpty {
            session.addOutput(output)
        }

        session.startRunning()
    }

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        let request = VNDetectFaceRectanglesRequest { [weak self] request, _ in
            guard let faces = request.results as? [VNFaceObservation] else { return }
            DispatchQueue.main.async {
                self?.onFacesDetected?(faces)
            }
        }

        let handler = VNImageRequestHandler(
            cmSampleBuffer: sampleBuffer,
            orientation: .up
        )

        try? handler.perform([request])
    }
}
