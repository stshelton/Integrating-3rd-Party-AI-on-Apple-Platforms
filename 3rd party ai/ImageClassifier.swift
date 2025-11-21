//
//  ImageClassifier.swift
//  3rd party ai
//
//  Created by Spencer Shelton on 11/20/25.
//

import CoreML
import Foundation
import ImageIO
import Vision

struct ClassificationPrediction: Identifiable {
    let id = UUID()
    let label: String
    let confidence: Double
}

enum ImageClassifierError: Error {
    case modelNotFound
    case invalidResults
}

extension ImageClassifierError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .modelNotFound:
            return "Unable to locate the Core ML model in the bundle."
        case .invalidResults:
            return "The model did not return classification results."
        }
    }
}

actor ImageClassifier {
    private let vnModel: VNCoreMLModel

    init(modelName: String? = nil) throws {
        let modelURL: URL

        if let modelName {
            guard let url = Bundle.main.url(forResource: modelName, withExtension: "mlmodelc") else {
                throw ImageClassifierError.modelNotFound
            }
            modelURL = url
        } else if let url = Bundle.main.urls(forResourcesWithExtension: "mlmodelc", subdirectory: nil)?.first {
            modelURL = url
        } else {
            throw ImageClassifierError.modelNotFound
        }

        let configuration = MLModelConfiguration()
        configuration.computeUnits = .cpuAndGPU

        let mlModel: MLModel

        do {
            mlModel = try MLModel(contentsOf: modelURL, configuration: configuration)
        } catch {
            let fallbackConfiguration = MLModelConfiguration()
            fallbackConfiguration.computeUnits = .cpuOnly
            mlModel = try MLModel(contentsOf: modelURL, configuration: fallbackConfiguration)
        }

        self.vnModel = try VNCoreMLModel(for: mlModel)
    }

    func classify(
        _ image: CGImage,
        orientation: CGImagePropertyOrientation = .up,
        topK: Int = 3
    ) async throws -> [ClassificationPrediction] {
        let request = VNCoreMLRequest(model: vnModel)
        request.imageCropAndScaleOption = .centerCrop

        let handler = VNImageRequestHandler(cgImage: image, orientation: orientation)
        try handler.perform([request])

        guard let results = request.results else {
            throw ImageClassifierError.invalidResults
        }

        if let classifications = results as? [VNClassificationObservation] {
            let predictions = classifications.prefix(topK).map { observation in
                ClassificationPrediction(
                    label: observation.identifier,
                    confidence: Double(observation.confidence)
                )
            }

            if predictions.isEmpty {
                throw ImageClassifierError.invalidResults
            }

            return predictions
        }

        if let detectedObjects = results as? [VNRecognizedObjectObservation] {
            let labels = detectedObjects
                .flatMap { $0.labels.prefix(1) }
                .sorted { $0.confidence > $1.confidence }
                .prefix(topK)

            let predictions = labels.map { label in
                ClassificationPrediction(
                    label: label.identifier,
                    confidence: Double(label.confidence)
                )
            }

            if predictions.isEmpty {
                throw ImageClassifierError.invalidResults
            }

            return predictions
        }

        throw ImageClassifierError.invalidResults
    }
}

