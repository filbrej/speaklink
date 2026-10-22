//
//  DrawingScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 11/20/24.
//

import SwiftUI
import PencilKit
import UniformTypeIdentifiers

struct DrawingScreen: View {
    @EnvironmentObject var store: Store
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @AppStorage(AppStorageKeys.hapticsEnabled) private var hapticsEnabled = true
    @AppStorage(AppStorageKeys.userDrawingCount) private var drawingCount = 0

    @StateObject private var canvas = CanvasController()

    // Tool state (Pro values are clamped back to the free set when locked)
    @State private var brush: BrushKind = .pen
    @State private var brushBeforeEraser: BrushKind = .pen
    @State private var inkColor: Color = .black
    @State private var lineWidth: CGFloat = BrushKind.freeWidth
    @State private var paper: PaperStyle = .blank

    @State private var showOptions = false
    @State private var showClearConfirmation = false
    @State private var showUpsell = false
    @State private var presentedDrawing: PresentedDrawing?
    @State private var canvasSize: CGSize = .zero
    @State private var actionTick = 0

    // MARK: - Derived state

    private var toolsLocked: Bool {
        store.isFeatureLocked(.drawingTools)
    }

    /// Free users get `Constants.amountOfFreeDrawings` drawings (counted when a drawing is cleared)
    private var hasReachedDrawingLimit: Bool {
        drawingCount >= Constants.amountOfFreeDrawings && !store.isSubscribed()
    }

    private var remainingFreeDrawings: Int {
        max(0, Constants.amountOfFreeDrawings - drawingCount)
    }

    private var effectiveBrush: BrushKind {
        toolsLocked && brush.isPro ? .pen : brush
    }

    private var effectiveColor: Color {
        toolsLocked ? .black : inkColor
    }

    private var effectiveWidth: CGFloat {
        toolsLocked ? BrushKind.freeWidth : lineWidth
    }

    private var effectivePaper: PaperStyle {
        toolsLocked ? .blank : paper
    }

    private var currentTool: any PKTool {
        effectiveBrush.tool(color: UIColor(effectiveColor), width: effectiveWidth)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                canvasArea

                if hasReachedDrawingLimit {
                    LimitReachedCard {
                        showUpsell = true
                    }
                    .frame(maxHeight: .infinity)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                } else {
                    ToolPalette(
                        brush: $brush,
                        inkColor: $inkColor,
                        lineWidth: $lineWidth,
                        paper: $paper,
                        showOptions: $showOptions,
                        activeBrush: effectiveBrush,
                        activeColor: effectiveColor,
                        activePaper: effectivePaper,
                        toolsLocked: toolsLocked,
                        onLockedTap: { showUpsell = true }
                    )
                    .frame(maxWidth: horizontalSizeClass == .regular ? 640 : .infinity)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                }
            }
            .overlay(alignment: .top) {
                // Only surface the free limit when one drawing is left
                if !store.isSubscribed() && !hasReachedDrawingLimit && remainingFreeDrawings <= 1 {
                    freeDrawingsChip
                        .padding(.top, 8)
                }
            }
            .navigationTitle("Draw")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .confirmationDialog(
                "Clear the drawing?",
                isPresented: $showClearConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear Drawing", role: .destructive) {
                    clearCanvas()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                if store.isSubscribed() {
                    Text("This can't be undone.")
                } else {
                    Text("This can't be undone. Starting a new drawing uses one of your free drawings (\(remainingFreeDrawings) left).")
                }
            }
            .fullScreenCover(item: $presentedDrawing) { drawing in
                PresentationView(drawing: drawing)
            }
            .animation(.spring(duration: 0.3), value: hasReachedDrawingLimit)
        }
        .premiumFeatureOverlay(for: .drawingTools, isPresented: $showUpsell) {
            showUpsell = false
        }
        .onAppear {
            canvas.onPencilTap = toggleEraser
        }
        .onChange(of: paper) { oldValue, newValue in
            // Keep ink readable when switching between light paper and the dark board
            if newValue == .board, inkColor == .black {
                inkColor = .white
            } else if oldValue == .board, newValue != .board, inkColor == .white {
                inkColor = .black
            }
        }
        .sensoryFeedback(.selection, trigger: brush) { _, _ in hapticsEnabled }
        .sensoryFeedback(.selection, trigger: inkColor) { _, _ in hapticsEnabled }
        .sensoryFeedback(.selection, trigger: paper) { _, _ in hapticsEnabled }
        .sensoryFeedback(.impact(weight: .light), trigger: actionTick) { _, _ in hapticsEnabled }
    }

    // MARK: - Canvas

    private var canvasArea: some View {
        CanvasRepresentable(
            controller: canvas,
            tool: currentTool,
            isEnabled: !hasReachedDrawingLimit
        )
        .background {
            PaperBackground(paper: effectivePaper)
        }
        .overlay {
            if canvas.isEmpty && !hasReachedDrawingLimit {
                emptyHint
            }
        }
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { newSize in
            canvasSize = newSize
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Drawing canvas")
        .accessibilityHint("Draw or write with your finger or Apple Pencil")
    }

    private var emptyHint: some View {
        VStack(spacing: 10) {
            Image(systemName: "hand.draw")
                .font(.system(size: 44, weight: .light))
            Text("Draw or write here")
                .font(.title3.weight(.semibold))
                .fontDesign(.rounded)
            Text("Tap Show to hold it up for someone")
                .font(.subheadline)
        }
        .foregroundStyle(effectivePaper.hintColor)
        .multilineTextAlignment(.center)
        .padding(.bottom, 120)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var freeDrawingsChip: some View {
        Button {
            showUpsell = true
        } label: {
            Label(
                "\(remainingFreeDrawings) of \(Constants.amountOfFreeDrawings) free drawings left",
                systemImage: "scribble.variable"
            )
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.regularMaterial, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows what Pro includes")
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarLeading) {
            Button {
                canvas.undo()
                actionTick += 1
            } label: {
                Image(systemName: "arrow.uturn.backward")
            }
            .disabled(!canvas.canUndo || hasReachedDrawingLimit)
            .accessibilityLabel("Undo")
            .accessibilityHint("Removes the last stroke")

            Button {
                canvas.redo()
                actionTick += 1
            } label: {
                Image(systemName: "arrow.uturn.forward")
            }
            .disabled(!canvas.canRedo || hasReachedDrawingLimit)
            .accessibilityLabel("Redo")
            .accessibilityHint("Brings back the last undone stroke")
        }

        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                showOptions = false
                showClearConfirmation = true
            } label: {
                Image(systemName: "trash")
            }
            .disabled(canvas.isEmpty || hasReachedDrawingLimit)
            .accessibilityLabel("Clear drawing")
            .accessibilityHint("Asks for confirmation before erasing everything")

            shareButton

            Button {
                presentDrawing()
            } label: {
                Label("Show", systemImage: "arrow.up.left.and.arrow.down.right")
                    .labelStyle(.titleAndIcon)
            }
            .disabled(canvas.isEmpty)
            .accessibilityLabel("Show full screen")
            .accessibilityHint("Shows the drawing large so you can hold it up for someone")
        }
    }

    @ViewBuilder
    private var shareButton: some View {
        if toolsLocked {
            Button {
                showUpsell = true
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .overlay(alignment: .topTrailing) {
                        MiniCrown()
                            .offset(x: 8, y: -6)
                    }
            }
            .disabled(canvas.isEmpty)
            .accessibilityLabel("Share or save drawing")
            .accessibilityValue("Pro feature")
            .accessibilityHint("Shows what Pro includes")
        } else {
            ShareLink(
                item: DrawingExport(
                    drawing: canvas.canvasView.drawing,
                    paper: effectivePaper,
                    canvasSize: canvasSize
                ),
                preview: SharePreview("SpeakLink Drawing", image: Image(systemName: "scribble.variable"))
            ) {
                Image(systemName: "square.and.arrow.up")
            }
            .disabled(canvas.isEmpty)
            .accessibilityLabel("Share or save drawing")
        }
    }

    // MARK: - Actions

    private func clearCanvas() {
        let hadContent = !canvas.isEmpty
        canvas.clear()
        actionTick += 1

        // A cleared drawing counts as one used free drawing (empty canvases don't count)
        if hadContent && !store.isSubscribed() {
            drawingCount += 1
        }
    }

    private func presentDrawing() {
        let image = DrawingRenderer.image(
            drawing: canvas.canvasView.drawing,
            paper: effectivePaper,
            canvasSize: canvasSize,
            cropToContent: true
        )
        presentedDrawing = PresentedDrawing(
            image: image,
            background: Color(effectivePaper.backgroundColor),
            isDark: effectivePaper == .board
        )
    }

    /// Apple Pencil double-tap toggles the eraser (eraser is free)
    private func toggleEraser() {
        guard !hasReachedDrawingLimit else { return }
        if brush == .eraser {
            brush = brushBeforeEraser
        } else {
            brushBeforeEraser = brush
            brush = .eraser
        }
    }
}

// MARK: - Brushes

private enum BrushKind: String, CaseIterable, Identifiable {
    case pen, marker, pencil, fountainPen, highlighter, eraser

    static let freeWidth: CGFloat = 6
    static let widthRange: ClosedRange<CGFloat> = 2...30

    var id: String { rawValue }

    var isPro: Bool {
        switch self {
        case .pen, .eraser: false
        default: true
        }
    }

    var title: String {
        switch self {
        case .pen: "Pen"
        case .marker: "Marker"
        case .pencil: "Pencil"
        case .fountainPen: "Fountain pen"
        case .highlighter: "Highlighter"
        case .eraser: "Eraser"
        }
    }

    var iconName: String {
        switch self {
        case .pen: "pencil.tip"
        case .marker: "paintbrush.pointed.fill"
        case .pencil: "pencil"
        case .fountainPen: "signature"
        case .highlighter: "highlighter"
        case .eraser: "eraser.fill"
        }
    }

    func tool(color: UIColor, width: CGFloat) -> any PKTool {
        switch self {
        case .pen:
            return PKInkingTool(.pen, color: color, width: width)
        case .marker:
            return PKInkingTool(.marker, color: color, width: width * 1.5)
        case .pencil:
            return PKInkingTool(.pencil, color: color, width: width)
        case .fountainPen:
            return PKInkingTool(.fountainPen, color: color, width: width)
        case .highlighter:
            // Black or white would look muddy, so those highlight in yellow
            let base = color.isBlackOrWhite ? UIColor.systemYellow : color
            return PKInkingTool(.marker, color: base.withAlphaComponent(0.35), width: max(width * 3, 18))
        case .eraser:
            return PKEraserTool(.bitmap, width: max(width * 3, 24))
        }
    }
}

private extension UIColor {
    /// True for black or white, whatever color space the color was made in
    var isBlackOrWhite: Bool {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        guard getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return false }
        let isNeutral = abs(red - green) < 0.02 && abs(green - blue) < 0.02
        return isNeutral && (red < 0.05 || red > 0.95)
    }
}

// MARK: - Paper

private enum PaperStyle: String, CaseIterable, Identifiable {
    case blank, lined, grid, board

    var id: String { rawValue }

    var title: String {
        switch self {
        case .blank: "Blank"
        case .lined: "Lined"
        case .grid: "Grid"
        case .board: "Board"
        }
    }

    var backgroundColor: UIColor {
        switch self {
        case .board: UIColor(red: 0.11, green: 0.13, blue: 0.14, alpha: 1)
        default: .white
        }
    }

    private var lineColor: UIColor {
        switch self {
        case .lined: UIColor(red: 0.55, green: 0.75, blue: 0.95, alpha: 0.6)
        case .grid: UIColor(white: 0.6, alpha: 0.35)
        default: .clear
        }
    }

    var hintColor: Color {
        self == .board ? .white.opacity(0.4) : .black.opacity(0.3)
    }

    /// Shared by the on-screen background and image export so both match
    func draw(in context: CGContext, rect: CGRect) {
        context.setFillColor(backgroundColor.cgColor)
        context.fill(rect)

        let spacing: CGFloat = 32
        context.setStrokeColor(lineColor.cgColor)
        context.setLineWidth(1)

        switch self {
        case .blank, .board:
            return
        case .lined:
            var y = (floor(rect.minY / spacing) + 1) * spacing
            while y < rect.maxY {
                context.move(to: CGPoint(x: rect.minX, y: y))
                context.addLine(to: CGPoint(x: rect.maxX, y: y))
                y += spacing
            }
        case .grid:
            var x = floor(rect.minX / spacing) * spacing
            while x < rect.maxX {
                context.move(to: CGPoint(x: x, y: rect.minY))
                context.addLine(to: CGPoint(x: x, y: rect.maxY))
                x += spacing
            }
            var y = floor(rect.minY / spacing) * spacing
            while y < rect.maxY {
                context.move(to: CGPoint(x: rect.minX, y: y))
                context.addLine(to: CGPoint(x: rect.maxX, y: y))
                y += spacing
            }
        }
        context.strokePath()
    }
}

private struct PaperBackground: View {
    let paper: PaperStyle

    var body: some View {
        Canvas { context, size in
            context.withCGContext { cgContext in
                paper.draw(in: cgContext, rect: CGRect(origin: .zero, size: size))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: paper)
        .accessibilityHidden(true)
    }
}

// MARK: - Canvas controller

/// Owns the PKCanvasView and a simple snapshot-based undo/redo history
private final class CanvasController: NSObject, ObservableObject, PKCanvasViewDelegate, UIPencilInteractionDelegate {
    let canvasView = PKCanvasView()

    @Published private(set) var canUndo = false
    @Published private(set) var canRedo = false
    @Published private(set) var isEmpty = true

    var onPencilTap: (() -> Void)?

    private var undoStack: [PKDrawing] = []
    private var redoStack: [PKDrawing] = []
    private var lastDrawing = PKDrawing()
    private var isApplying = false
    private let maxHistory = 60

    override init() {
        super.init()
        canvasView.drawingPolicy = .anyInput
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        canvasView.isScrollEnabled = false
        canvasView.contentInsetAdjustmentBehavior = .never
        // Keep ink colors literal so black stays black on paper in Dark Mode
        canvasView.overrideUserInterfaceStyle = .light
        canvasView.delegate = self

        let pencilInteraction = UIPencilInteraction(delegate: self)
        canvasView.addInteraction(pencilInteraction)
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(canvasView.drawing)
        apply(previous)
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(canvasView.drawing)
        apply(next)
    }

    func clear() {
        undoStack.removeAll()
        redoStack.removeAll()
        apply(PKDrawing())
    }

    private func apply(_ drawing: PKDrawing) {
        isApplying = true
        canvasView.drawing = drawing
        isApplying = false
        lastDrawing = drawing
        refresh()
    }

    private func refresh() {
        isEmpty = canvasView.drawing.strokes.isEmpty
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
    }

    // MARK: PKCanvasViewDelegate

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        guard !isApplying else { return }
        undoStack.append(lastDrawing)
        if undoStack.count > maxHistory {
            undoStack.removeFirst()
        }
        redoStack.removeAll()
        lastDrawing = canvasView.drawing
        refresh()
    }

    // MARK: UIPencilInteractionDelegate

    func pencilInteraction(_ interaction: UIPencilInteraction, didReceiveTap tap: UIPencilInteraction.Tap) {
        guard UIPencilInteraction.preferredTapAction != .ignore else { return }
        onPencilTap?()
    }
}

private struct CanvasRepresentable: UIViewRepresentable {
    let controller: CanvasController
    let tool: any PKTool
    let isEnabled: Bool

    func makeUIView(context: Context) -> PKCanvasView {
        controller.canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        uiView.tool = tool
        uiView.isUserInteractionEnabled = isEnabled
    }
}

// MARK: - Tool palette

private struct ToolPalette: View {
    @Binding var brush: BrushKind
    @Binding var inkColor: Color
    @Binding var lineWidth: CGFloat
    @Binding var paper: PaperStyle
    @Binding var showOptions: Bool
    let activeBrush: BrushKind
    let activeColor: Color
    let activePaper: PaperStyle
    let toolsLocked: Bool
    let onLockedTap: () -> Void

    @ScaledMetric(relativeTo: .body) private var toolSize: CGFloat = 44

    private let palette: [(color: Color, name: String)] = [
        (.black, "Black"), (.white, "White"), (.gray, "Gray"), (.red, "Red"),
        (.orange, "Orange"), (.yellow, "Yellow"), (.green, "Green"), (.mint, "Mint"),
        (.blue, "Blue"), (.indigo, "Indigo"), (.purple, "Purple"), (.pink, "Pink"), (.brown, "Brown")
    ]

    var body: some View {
        VStack(spacing: 12) {
            if showOptions {
                optionsPanel
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                Divider()
            }

            ViewThatFits(in: .horizontal) {
                toolRow
                ScrollView(.horizontal, showsIndicators: false) {
                    toolRow
                }
            }
        }
        .padding(10)
        .modifier(FloatingPanelBackground())
        .animation(.spring(duration: 0.3), value: showOptions)
    }

    // MARK: Tools

    private var toolRow: some View {
        HStack(spacing: 4) {
            ForEach(BrushKind.allCases) { kind in
                toolButton(kind)
            }

            Divider()
                .frame(height: toolSize * 0.7)
                .padding(.horizontal, 4)

            Button {
                showOptions.toggle()
            } label: {
                Circle()
                    .fill(activeColor)
                    .frame(width: toolSize * 0.62, height: toolSize * 0.62)
                    .overlay(Circle().strokeBorder(.primary.opacity(0.25), lineWidth: 1))
                    .padding(4)
                    .overlay(
                        Circle().strokeBorder(showOptions ? Theme.accent : .secondary.opacity(0.4), lineWidth: 2.5)
                    )
                    .frame(width: toolSize, height: toolSize)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Colors, size and paper")
            .accessibilityValue(showOptions ? "Expanded" : "Collapsed")
            .accessibilityHint("Shows more drawing options")
        }
    }

    private func toolButton(_ kind: BrushKind) -> some View {
        let isSelected = activeBrush == kind
        let isLocked = toolsLocked && kind.isPro

        return Button {
            if isLocked {
                onLockedTap()
            } else {
                brush = kind
            }
        } label: {
            Image(systemName: kind.iconName)
                .font(.system(size: toolSize * 0.42, weight: .semibold))
                .foregroundStyle(isSelected ? Theme.accent : (isLocked ? .secondary : .primary))
                .frame(width: toolSize, height: toolSize)
                .background(
                    RoundedRectangle(cornerRadius: Theme.smallCornerRadius, style: .continuous)
                        .fill(isSelected ? Theme.accent.opacity(0.18) : .clear)
                )
                .overlay(alignment: .topTrailing) {
                    if isLocked {
                        MiniCrown()
                            .offset(x: -2, y: 2)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(kind.title)
        .accessibilityValue(isLocked ? "Pro feature" : "")
        .accessibilityHint(isLocked ? "Shows what Pro includes" : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: Options

    private var optionsPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Colors, size & paper")
                    .font(.subheadline.weight(.semibold))
                if toolsLocked {
                    PremiumBadge()
                }
                Spacer()
            }
            .accessibilityElement(children: .combine)

            colorRow
            widthRow
            paperRow
        }
    }

    private var colorRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(palette, id: \.name) { swatch in
                    let isLocked = toolsLocked && swatch.color != .black
                    let isSelected = activeColor == swatch.color

                    Button {
                        if isLocked {
                            onLockedTap()
                        } else {
                            inkColor = swatch.color
                        }
                    } label: {
                        Circle()
                            .fill(swatch.color)
                            .frame(width: 32, height: 32)
                            .overlay(Circle().strokeBorder(.primary.opacity(0.2), lineWidth: 1))
                            .padding(3)
                            .overlay(
                                Circle().strokeBorder(isSelected ? Theme.accent : .clear, lineWidth: 3)
                            )
                            .opacity(isLocked ? 0.45 : 1)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(swatch.name)
                    .accessibilityValue(isLocked ? "Pro feature" : "")
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }

                if toolsLocked {
                    Button(action: onLockedTap) {
                        Circle()
                            .fill(AngularGradient(colors: [.red, .yellow, .green, .blue, .purple, .red], center: .center))
                            .frame(width: 32, height: 32)
                            .opacity(0.45)
                            .overlay(alignment: .topTrailing) { MiniCrown() }
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Custom color")
                    .accessibilityValue("Pro feature")
                } else {
                    ColorPicker("Custom color", selection: $inkColor, supportsOpacity: false)
                        .labelsHidden()
                        .frame(width: 44, height: 44)
                }
            }
        }
    }

    private var widthRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "lineweight")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            Slider(
                value: toolsLocked ? .constant(BrushKind.freeWidth) : $lineWidth,
                in: BrushKind.widthRange,
                step: 1
            )
            .disabled(toolsLocked)
            .accessibilityLabel("Line width")
            .accessibilityValue("\(Int(toolsLocked ? BrushKind.freeWidth : lineWidth)) points")

            Circle()
                .fill(activeColor == .white ? Color.gray : activeColor)
                .frame(
                    width: toolsLocked ? BrushKind.freeWidth : lineWidth,
                    height: toolsLocked ? BrushKind.freeWidth : lineWidth
                )
                .frame(width: 32, height: 32)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .onTapGesture {
            if toolsLocked { onLockedTap() }
        }
    }

    private var paperRow: some View {
        HStack(spacing: 8) {
            ForEach(PaperStyle.allCases) { style in
                let isLocked = toolsLocked && style != .blank
                let isSelected = activePaper == style

                Button {
                    if isLocked {
                        onLockedTap()
                    } else {
                        paper = style
                    }
                } label: {
                    VStack(spacing: 4) {
                        PaperBackground(paper: style)
                            .frame(height: 34)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(isSelected ? Theme.accent : .primary.opacity(0.15), lineWidth: isSelected ? 2.5 : 1)
                            )
                            .overlay(alignment: .topTrailing) {
                                if isLocked {
                                    MiniCrown().offset(x: 4, y: -4)
                                }
                            }
                        Text(style.title)
                            .font(.caption)
                            .foregroundStyle(isSelected ? .primary : .secondary)
                    }
                    .opacity(isLocked ? 0.6 : 1)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(style.title) paper")
                .accessibilityValue(isLocked ? "Pro feature" : "")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

/// Tiny lock marker for locked items that are too small for a full PremiumBadge
private struct MiniCrown: View {
    var body: some View {
        Image(systemName: "lock.fill")
            .font(.system(size: 8, weight: .bold))
            .foregroundStyle(.secondary)
            .padding(3)
            .background(Color(.tertiarySystemFill), in: Circle())
            .accessibilityHidden(true)
    }
}

/// Liquid Glass on iOS 26, material card before that
private struct FloatingPanelBackground: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular, in: shape)
        } else {
            content
                .background(.regularMaterial, in: shape)
                .overlay(shape.strokeBorder(.primary.opacity(0.08), lineWidth: 1))
                .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        }
    }
}

// MARK: - Limit reached

private struct LimitReachedCard: View {
    let onUpgrade: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "scribble.variable")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Theme.premiumGradient)
                .accessibilityHidden(true)

            Text("You've used your \(Constants.amountOfFreeDrawings) free drawings")
                .font(.title3.bold())
                .fontDesign(.rounded)
                .multilineTextAlignment(.center)

            Text("Pro gives you unlimited drawings, every color and brush, paper styles, and sharing.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button(action: onUpgrade) {
                Label("See Pro", systemImage: "crown.fill")
            }
            .buttonStyle(PrimaryButtonStyle(gradient: Theme.premiumGradient))
            .padding(.top, 4)
        }
        .cardStyle(padding: 24)
        .shadow(color: .black.opacity(0.12), radius: 20, y: 8)
        .frame(maxWidth: 420)
        .padding(Theme.spacing)
    }
}

// MARK: - Show mode

private struct PresentedDrawing: Identifiable {
    let id = UUID()
    let image: UIImage
    let background: Color
    let isDark: Bool
}

/// Full-screen view for holding the device up to show someone
private struct PresentationView: View {
    let drawing: PresentedDrawing
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppStorageKeys.hapticsEnabled) private var hapticsEnabled = true
    @State private var isFlipped = false
    @State private var showControls = true

    var body: some View {
        ZStack {
            drawing.background
                .ignoresSafeArea()

            Image(uiImage: drawing.image)
                .resizable()
                .scaledToFit()
                .padding(20)
                .rotationEffect(.degrees(isFlipped ? 180 : 0))
                .animation(.spring(duration: 0.4), value: isFlipped)
                .accessibilityLabel("Your drawing")
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) {
                showControls.toggle()
            }
        }
        .overlay(alignment: .top) {
            if showControls {
                HStack {
                    controlButton("Done", systemImage: "xmark") {
                        dismiss()
                    }
                    .accessibilityHint("Returns to the drawing")

                    Spacer()

                    controlButton("Flip", systemImage: "rotate.right") {
                        isFlipped.toggle()
                    }
                    .accessibilityHint("Turns the drawing upside down for the person across from you")
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .transition(.opacity)
            }
        }
        .environment(\.colorScheme, drawing.isDark ? .dark : .light)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .sensoryFeedback(.impact(weight: .light), trigger: isFlipped) { _, _ in hapticsEnabled }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func controlButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(width: 56, height: 56)
                .background(.regularMaterial, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

// MARK: - Export

private enum DrawingRenderer {
    /// Renders the drawing on its paper. `cropToContent` frames just the strokes (for Show mode).
    static func image(drawing: PKDrawing, paper: PaperStyle, canvasSize: CGSize, cropToContent: Bool) -> UIImage {
        let contentBounds = drawing.bounds
        var rect: CGRect

        if cropToContent, !contentBounds.isNull, !contentBounds.isEmpty {
            rect = contentBounds.insetBy(dx: -40, dy: -40)
        } else {
            rect = CGRect(origin: .zero, size: canvasSize)
            if !contentBounds.isNull {
                rect = rect.union(contentBounds.insetBy(dx: -20, dy: -20))
            }
        }
        if rect.isEmpty {
            rect = CGRect(x: 0, y: 0, width: 1024, height: 768)
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(bounds: rect, format: format)
        return renderer.image { context in
            paper.draw(in: context.cgContext, rect: rect)

            // Render ink in light appearance so colors match what was drawn
            var ink = UIImage()
            UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
                ink = drawing.image(from: rect, scale: format.scale)
            }
            ink.draw(in: rect)
        }
    }
}

/// Lazily renders a PNG only when the user actually shares
private struct DrawingExport: Transferable {
    let drawing: PKDrawing
    let paper: PaperStyle
    let canvasSize: CGSize

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { export in
            let data = await MainActor.run {
                DrawingRenderer.image(
                    drawing: export.drawing,
                    paper: export.paper,
                    canvasSize: export.canvasSize,
                    cropToContent: false
                ).pngData()
            }
            guard let data else { throw CocoaError(.fileWriteUnknown) }
            return data
        }
        .suggestedFileName("SpeakLink Drawing.png")
    }
}

#Preview {
    DrawingScreen()
        .environmentObject(Store())
}
