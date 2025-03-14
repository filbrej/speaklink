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
    @EnvironmentObject var store: Store
    
    // Add states for drawing limit and subscription
    @State private var drawingCount: Int = UserDefaults.standard.integer(forKey: AppStorageKeys.userDrawingCount)
    @State private var showSubscriptionScreen = false
    @State private var isCanvasEmpty = true
    @State private var showingSavePrompt = false
    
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
    
    // Calculate if the user has reached the drawing limit
    private var hasReachedDrawingLimit: Bool {
        return drawingCount >= Constants.amountOfFreeDrawings
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: dynamicPadding) {
                if !store.isSubscribed() {
                    HStack {
                        Text("Free drawings used: \(drawingCount)/\(Constants.amountOfFreeDrawings)")
                            .font(dynamicTypeSize >= .xxLarge ? .title3 : .callout)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, dynamicPadding)
                    .accessibilityLabel("Free drawings: \(drawingCount) out of \(Constants.amountOfFreeDrawings)")
                }
                
                DrawingCanvas(
                    canvasView: $canvasView,
                    drawing: $currentDrawing,
                    selectedColor: $selectedColor,
                    lineWidth: $lineWidth,
                    onDrawingChanged: { isEmpty in
                        isCanvasEmpty = isEmpty
                    }
                )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(UIColor.systemBackground))
                    .cornerRadius(15)
                    .shadow(radius: 3)
                    .padding(dynamicPadding)
                    .accessibilityLabel("Drawing canvas")
                    .accessibilityHint("Draw with your finger on this canvas")
                    .disabled(hasReachedDrawingLimit)
                    .overlay(
                        Group {
                            if hasReachedDrawingLimit {
                                subscriptionUpsellView
                            }
                        }
                    )
                
                ToolbarView(
                    selectedColor: $selectedColor,
                    lineWidth: $lineWidth,
                    showingColorPicker: $showingColorPicker,
                    onClear: clearCanvas,
                    onSave: { showingSavePrompt = true },
                    canSave: !isCanvasEmpty && !hasReachedDrawingLimit,
                    dynamicTypeSize: dynamicTypeSize,
                    spacing: toolbarSpacing
                )
                .padding(.horizontal, dynamicPadding)
                .padding(.bottom, dynamicPadding * 0.6)
            }
            .navigationTitle("Drawing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        undoLastStroke()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(dynamicTypeSize >= .xxLarge ? .title3 : .body)
                    }
                    .accessibilityLabel("Undo")
                    .accessibilityHint("Tap to undo the last drawing stroke")
                    .accessibilityAddTraits(.isButton)
                    .disabled(hasReachedDrawingLimit)
                }
            }
            .sheet(isPresented: $showingColorPicker) {
                ColorPicker("Select a color", selection: $selectedColor)
                    .padding(dynamicPadding)
                    .presentationDetents([.height(dynamicTypeSize >= .xxLarge ? 250 : 200)])
                    .accessibilityHint("Choose a custom color for drawing")
            }
            .fullScreenCover(isPresented: $showSubscriptionScreen) {
                SubscriptionScreen()
            }
            .alert("Save Drawing", isPresented: $showingSavePrompt) {
                Button("Cancel", role: .cancel) { }
                Button("Save") {
                    saveDrawing()
                }
            } message: {
                Text("Do you want to save this drawing?")
            }
        }
    }
    
    private var subscriptionUpsellView: some View {
        VStack {
            Text("Upgrade to Premium")
                .font(.title2.bold())
                .padding(.bottom, 8)
            
            Text("You've reached the limit of \(Constants.amountOfFreeDrawings) free drawings")
                .multilineTextAlignment(.center)
                .padding(.bottom, 16)
            
            Button {
                showSubscriptionScreen = true
            } label: {
                Text("Subscribe Now")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(10)
            }
        }
        .padding(25)
        .background(Color(UIColor.systemBackground).opacity(0.95))
        .cornerRadius(15)
        .shadow(radius: 5)
        .padding(dynamicPadding * 2)
    }
    
    private func clearCanvas() {
        currentDrawing = PKDrawing()
        canvasView.drawing = currentDrawing
        isCanvasEmpty = true
    }
    
    private func undoLastStroke() {
        canvasView.undoManager?.undo()
    }
    
    private func saveDrawing() {
        // Only save if we haven't reached the limit
        guard !hasReachedDrawingLimit else {
            showSubscriptionScreen = true
            return
        }
        
        // Don't save empty drawings
        guard !isCanvasEmpty else { return }
        
        // Add current drawing to drawings array
        drawings.append(currentDrawing)
        
        // Update drawing count and save to UserDefaults
        drawingCount += 1
        UserDefaults.standard.set(drawingCount, forKey: AppStorageKeys.userDrawingCount)
        
        // Clear canvas for new drawing
        clearCanvas()
        
        // Check if we've now reached the limit
        if hasReachedDrawingLimit {
            showSubscriptionScreen = true
        }
    }
}

private struct DrawingCanvas: UIViewRepresentable {
    @Binding var canvasView: PKCanvasView
    @Binding var drawing: PKDrawing
    @Binding var selectedColor: Color
    @Binding var lineWidth: CGFloat
    var onDrawingChanged: ((Bool) -> Void)?
    
    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.drawingPolicy = .anyInput
        canvasView.tool = PKInkingTool(.pen, color: UIColor(selectedColor), width: lineWidth)
        canvasView.isOpaque = false
        canvasView.backgroundColor = .clear
        canvasView.drawing = drawing
        canvasView.delegate = context.coordinator
        
        canvasView.undoManager?.addObserver(context.coordinator, forKeyPath: "canUndo", options: [.new], context: nil)
        
        return canvasView
    }
    
    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        uiView.tool = PKInkingTool(.pen, color: UIColor(selectedColor), width: lineWidth)
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: DrawingCanvas
        
        init(_ parent: DrawingCanvas) {
            self.parent = parent
            super.init()
        }
        
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            parent.drawing = canvasView.drawing
            parent.onDrawingChanged?(canvasView.drawing.strokes.isEmpty)
        }
        
        deinit {
            parent.canvasView.undoManager?.removeObserver(self, forKeyPath: "canUndo")
        }
    }
}

private struct ToolbarView: View {
    @Binding var selectedColor: Color
    @Binding var lineWidth: CGFloat
    @Binding var showingColorPicker: Bool
    let onClear: () -> Void
    var onSave: (() -> Void)?
    var canSave: Bool = true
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
            sizeSlider
            colorSelector
            
            HStack(spacing: 20) {
                clearButton
                
                if let onSave = onSave {
                    saveButton(onSave: onSave)
                }
            }
        }
    }
    
    private var sizeSlider: some View {
        VStack(alignment: .leading) {
            Text("Line Width")
                .font(dynamicTypeSize >= .xxLarge ? .title3 : .callout)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            
            Slider(value: $lineWidth, in: 1...20, step: 1)
                .accessibilityLabel("Line width")
                .accessibilityValue("\(Int(lineWidth)) points")
                .accessibilityHint("Adjust the thickness of the drawing line")
        }
    }
    
    private var colorSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: dynamicTypeSize >= .xxLarge ? 14 : 10) {
                ForEach(colors, id: \.self) { color in
                    colorButton(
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
    }
    
    private var clearButton: some View {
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
        .disabled(!canSave)
        .accessibilityHint("Clears the drawing canvas")
        
    }
    
    private func saveButton(onSave: @escaping () -> Void) -> some View {
        Button {
            onSave()
        } label: {
            Label("Save", systemImage: "square.and.arrow.down")
                .font(dynamicTypeSize >= .xxLarge ? .title3 : .body)
                .foregroundColor(.white)
                .padding(.horizontal, dynamicTypeSize >= .xxLarge ? 25 : 20)
                .padding(.vertical, buttonPadding)
                .background(canSave ? Color.blue : Color.gray)
                .cornerRadius(8)
        }
        .disabled(!canSave)
        .accessibilityHint("Save your drawing")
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
    
    @ViewBuilder
    private func colorButton(
        color: Color,
        isSelected: Bool,
        size: CGFloat,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            action()
        } label: {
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
        .environmentObject(Store())
}
