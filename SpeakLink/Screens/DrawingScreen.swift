//
//  DrawingScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 11/20/24.
//

import SwiftUI
import PencilKit

struct DrawingScreen: View {
    @State private var canvasView = PKCanvasView()
    @State private var drawings: [PKDrawing] = []
    @State private var currentDrawing: PKDrawing = PKDrawing()
    @State private var showingColorPicker = false
    @State private var selectedColor: Color = .black
    @State private var lineWidth: CGFloat = 5.0
    
    var body: some View {
        NavigationStack {
            VStack {
                DrawingCanvas(
                    canvasView: $canvasView,
                    drawing: $currentDrawing,
                    selectedColor: $selectedColor,
                    lineWidth: $lineWidth
                )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(UIColor.systemBackground))
                    .cornerRadius(15)
                    .shadow(radius: 3)
                    .padding()
                
                ToolbarView(
                    selectedColor: $selectedColor,
                    lineWidth: $lineWidth,
                    showingColorPicker: $showingColorPicker,
                    onClear: clearCanvas,
                    onSave: saveDrawing
                )
                .padding(.horizontal)
                .padding(.bottom, 10)
            }
            .navigationTitle("Drawing")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingColorPicker) {
                ColorPicker("Select a color", selection: $selectedColor)
                    .padding()
                    .presentationDetents([.height(200)])
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        saveDrawing()
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                }
            }
        }
    }
    
    private func clearCanvas() {
        currentDrawing = PKDrawing()
        canvasView.drawing = currentDrawing
    }
    
    private func saveDrawing() {
        let image = canvasView.drawing.image(from: canvasView.bounds, scale: UIScreen.main.scale)
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        
        // Show a brief success message
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
}

struct DrawingCanvas: UIViewRepresentable {
    @Binding var canvasView: PKCanvasView
    @Binding var drawing: PKDrawing
    @Binding var selectedColor: Color
    @Binding var lineWidth: CGFloat
    
    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.drawingPolicy = .anyInput
        canvasView.tool = PKInkingTool(.pen, color: UIColor(selectedColor), width: lineWidth)
        canvasView.isOpaque = false
        canvasView.backgroundColor = .clear
        canvasView.drawing = drawing
        canvasView.delegate = context.coordinator
        return canvasView
    }
    
    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        // Only update the tool when color or line width changes
        uiView.tool = PKInkingTool(.pen, color: UIColor(selectedColor), width: lineWidth)
        
        // Don't reset the drawing here - it'll lose changes
        // Let the coordinator handle drawing updates
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: DrawingCanvas
        
        init(_ parent: DrawingCanvas) {
            self.parent = parent
        }
        
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            // Update the binding only when drawing actually changes
            parent.drawing = canvasView.drawing
        }
    }
}

struct ToolbarView: View {
    @Binding var selectedColor: Color
    @Binding var lineWidth: CGFloat
    @Binding var showingColorPicker: Bool
    let onClear: () -> Void
    let onSave: () -> Void
    
    let colors: [Color] = [.black, .blue, .red, .green, .orange, .purple]
    
    var body: some View {
        VStack(spacing: 15) {
            // Line width slider
            HStack {
                Text("Line Width")
                    .font(.callout)
                    .foregroundColor(.secondary)
                
                Slider(value: $lineWidth, in: 1...20, step: 1)
                
                Text("\(Int(lineWidth))")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .frame(width: 25)
            }
            
            // Color selection
            HStack {
                ForEach(colors, id: \.self) { color in
                    ColorButton(color: color, isSelected: selectedColor == color) {
                        selectedColor = color
                    }
                }
                
                Button {
                    showingColorPicker = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 30, height: 30)
                        .background(Color.gray)
                        .clipShape(Circle())
                }
            }
            
            // Action buttons
            HStack(spacing: 20) {
                Button {
                    onClear()
                } label: {
                    Label("Clear", systemImage: "trash")
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(Color.red)
                        .cornerRadius(8)
                }
                
                Button {
                    onSave()
                } label: {
                    Label("Save", systemImage: "square.and.arrow.down")
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(Color.mint)
                        .cornerRadius(8)
                }
            }
        }
    }
}

struct ColorButton: View {
    let color: Color
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: 30, height: 30)
                .overlay(
                    Circle()
                        .strokeBorder(isSelected ? Color.white : Color.clear, lineWidth: 3)
                )
                .shadow(color: isSelected ? .black.opacity(0.3) : .clear, radius: 2)
        }
    }
}

#Preview {
    DrawingScreen()
} 
