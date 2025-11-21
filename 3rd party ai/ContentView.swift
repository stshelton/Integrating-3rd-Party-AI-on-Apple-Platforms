//
//  ContentView.swift
//  3rd party ai
//
//  Created by Spencer Shelton on 11/19/25.
//

import CoreImage
import ImageIO
import PhotosUI
import SwiftUI
import Combine


struct ContentView: View {
    @State private var pickerItem: PhotosPickerItem?
    @StateObject private var viewModel = ContentViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label("Select Image", systemImage: "photo.on.rectangle.angled")
                            .font(.headline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(.blue.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .photosPickerStyle(.presentation)
                    .onChange(of: pickerItem) { _, newValue in
                        viewModel.loadImage(from: newValue)
                    }

                    if let image = viewModel.selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 280)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(radius: 6)
                            .padding(.horizontal)
                    } else {
                        ContentUnavailableView(
                            "No Image Selected",
                            systemImage: "photo",
                            description: Text("Choose an image to classify with the Ultralytics model.")
                        )
                        .padding(.horizontal)
                    }

                    if viewModel.isProcessing {
                        ProgressView("Analyzing image…")
                            .padding(.top, 8)
                    } else if let message = viewModel.errorMessage {
                        Text(message)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    } else if !viewModel.predictions.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Top Predictions")
                                .font(.headline)
                            ForEach(viewModel.predictions) { prediction in
                                HStack {
                                    Text(prediction.label)
                                    Spacer()
                                    Text(prediction.confidence.formatted(.percent.precision(.fractionLength(1))))
                                        .foregroundStyle(.secondary)
                                }
                                .font(.body.monospacedDigit())
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Image Classification")
        }
    }
}

#Preview {
    ContentView()
}


