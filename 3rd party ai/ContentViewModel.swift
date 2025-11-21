//
//  ContentViewModel.swift
//  3rd party ai
//
//  Created by Spencer Shelton on 11/20/25.
//


import CoreImage
import ImageIO
import PhotosUI
import SwiftUI
import Combine

@MainActor
class ContentViewModel: ObservableObject {
    @Published var selectedImage: UIImage?
    @Published var predictions: [ClassificationPrediction] = []
    @Published var isProcessing = false
    @Published var errorMessage: String? {
        didSet {
            if errorMessage != nil {
                predictions = []
            }
        }
    }

    private let classifier: ImageClassifier?
    private let ciContext = CIContext()

    init() {
        classifier = ContentViewModel.prepareClassifier()
    }

    func loadImage(from pickerItem: PhotosPickerItem?) {
        guard let pickerItem else {
            resetState()
            return
        }

        guard let classifier else {
            errorMessage = "Unable to locate the Core ML model in the app bundle."
            return
        }

        isProcessing = true
        errorMessage = nil

        Task {
            do {
                if let data = try await pickerItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data),
                   let cgImage = makeCGImage(from: image) {
                    selectedImage = image
                    let orientation = CGImagePropertyOrientation(image.imageOrientation)
                    predictions = try await classifier.classify(cgImage, orientation: orientation)
                } else {
                    throw ImageClassifierError.invalidResults
                }
            } catch {
                errorMessage = error.localizedDescription
            }

            isProcessing = false
        }
    }

    func resetState() {
        selectedImage = nil
        predictions = []
        errorMessage = nil
        isProcessing = false
    }

    private func makeCGImage(from image: UIImage) -> CGImage? {
        if let cgImage = image.cgImage {
            return cgImage
        }

        if let ciImage = image.ciImage {
            return ciContext.createCGImage(ciImage, from: ciImage.extent)
        }

        guard let data = image.pngData(), let recreated = UIImage(data: data) else {
            return nil
        }

        return recreated.cgImage
    }

    private static func prepareClassifier() -> ImageClassifier? {
        let preferredNames = ["yolov8x-cls", "yolov8m-oiv7"]

        for name in preferredNames {
            if let classifier = try? ImageClassifier(modelName: name) {
                return classifier
            }
        }

        return try? ImageClassifier()
    }
}


private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
