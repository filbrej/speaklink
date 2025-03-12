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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    private var dynamicPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 16
        case .large, .xLarge:
            return 20
        case .xxLarge, .xxxLarge:
            return 24
        default:
            return 28
        }
    }
    
    private var toolbarSpacing: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 15
        case .large, .xLarge:
            return 18
        case .xxLarge, .xxxLarge:
            return 22
        default:
            return 26
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: dynamicPadding) {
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
                    .padding(dynamicPadding)
                    .accessibilityLabel("Drawing canvas")
                    .accessibilityHint("Draw with your finger on this canvas")
                
                ToolbarView(
                    selectedColor: $selectedColor,
                    lineWidth: $lineWidth,
                    showingColorPicker: $showingColorPicker,
                    onClear: clearCanvas,
                    dynamicTypeSize: dynamicTypeSize,
                    spacing: toolbarSpacing
                )
                .padding(.horizontal, dynamicPadding)
                .padding(.bottom, dynamicPadding * 0.6)
            }
            .navigationTitle("Drawing")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingColorPicker) {
                ColorPicker("Select a color", selection: $selectedColor)
                    .padding(dynamicPadding)
                    .presentationDetents([.height(dynamicTypeSize >= .xxLarge ? 250 : 200)])
                    .accessibilityHint("Choose a custom color for drawing")
            }
        }
    }
    
    private func clearCanvas() {
        currentDrawing = PKDrawing()
        canvasView.drawing = currentDrawing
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
    let dynamicTypeSize: DynamicTypeSize
    let spacing: CGFloat

    let colors: [Color] = [.black, .blue, .red, .green, .orange, .purple]
    
    private var buttonFontSize: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 14
        case .large, .xLarge:
            return 16
        case .xxLarge:
            return 18
        default:
            return 20
        }
    }
    
    private var buttonPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 8
        case .large, .xLarge:
            return 10
        case .xxLarge, .xxxLarge:
            return 12
        default:
            return 14
        }
    }
    
    private var colorButtonSize: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 30
        case .large, .xLarge:
            return 35
        case .xxLarge, .xxxLarge:
            return 40
        default:
            return 45
        }
    }
    
    var body: some View {
        VStack(spacing: spacing) {
            // Line width slider
            HStack {
                Text("Line Width")
                    .font(dynamicTypeSize >= .xxLarge ? .title3 : .callout)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                
                Slider(value: $lineWidth, in: 1...20, step: 1)
                    .accessibilityLabel("Line width")
                    .accessibilityValue("\(Int(lineWidth)) points")
                    .accessibilityHint("Adjust the thickness of the drawing line")
                
                Text("\(Int(lineWidth))")
                    .font(dynamicTypeSize >= .xxLarge ? .title3 : .callout)
                    .foregroundColor(.secondary)
                    .frame(width: dynamicTypeSize >= .xxLarge ? 35 : 25)
                    .monospacedDigit()
            }
            
            // Color selection
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: dynamicTypeSize >= .xxLarge ? 14 : 10) {
                    ForEach(colors, id: \.self) { color in
                        ColorButton(
                            color: color,
                            isSelected: selectedColor == color,
                            size: colorButtonSize
                        ) {
                            selectedColor = color
                        }
                        .accessibilityLabel("\(colorName(for: color)) color")
                        .accessibilityAddTraits(selectedColor == color ? .isSelected : [])
                    }
                    
                    Button {
                        showingColorPicker = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: buttonFontSize, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: colorButtonSize, height: colorButtonSize)
                            .background(Color.gray)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Custom color")
                    .accessibilityHint("Open color picker to choose a custom color")
                }
                .padding(.vertical, 4)
            }
            .scrollDisabled(dynamicTypeSize < .xLarge)
            
            // Action buttons
            HStack(spacing: 20) {
                Button {
                    onClear()
                } label: {
                    Label("Clear", systemImage: "trash")
                        .font(dynamicTypeSize >= .xxLarge ? .title3 : .body)
                        .foregroundColor(.white)
                        .padding(.horizontal, dynamicTypeSize >= .xxLarge ? 25 : 20)
                        .padding(.vertical, buttonPadding)
                        .background(Color.red)
                        .cornerRadius(8)
                }
                .accessibilityHint("Clears the drawing canvas")
            }
        }
    }
    
    private func colorName(for color: Color) -> String {
        switch color {
        case .black: return "Black"
        case .blue: return "Blue"
        case .red: return "Red"
        case .green: return "Green"
        case .orange: return "Orange"
        case .purple: return "Purple"
        default: return "Selected"
        }
    }
}

struct ColorButton: View {
    let color: Color
    let isSelected: Bool
    let size: CGFloat
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: size, height: size)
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
