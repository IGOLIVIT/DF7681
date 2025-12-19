//
//  BalanceGridGame.swift
//  DF7681
//

import SwiftUI
import Combine

struct BalanceGridGameView: View {
    @ObservedObject var dataManager: GameDataManager
    let level: Int
    let difficulty: GameDifficulty
    let onComplete: (Bool) -> Void
    let onBack: () -> Void
    
    @StateObject private var gameState: BalanceGridGameState
    @State private var showContent = false
    @State private var showResult = false
    @State private var won = false
    
    init(dataManager: GameDataManager, level: Int, difficulty: GameDifficulty, onComplete: @escaping (Bool) -> Void, onBack: @escaping () -> Void) {
        self.dataManager = dataManager
        self.level = level
        self.difficulty = difficulty
        self.onComplete = onComplete
        self.onBack = onBack
        self._gameState = StateObject(wrappedValue: BalanceGridGameState(level: level, difficulty: difficulty))
    }
    
    var body: some View {
        ZStack {
            Color.deepNavy.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                gameHeader
                    .opacity(showContent ? 1 : 0)
                
                // Game area
                GeometryReader { geometry in
                    ZStack {
                        // Grid background
                        GridBackgroundView(size: geometry.size)
                        
                        // Balance points (controllable)
                        ForEach(Array(gameState.balancePoints.enumerated()), id: \.element.id) { index, point in
                            BalancePointView(
                                point: point,
                                isSelected: gameState.selectedPointIndex == index
                            )
                            .onTapGesture {
                                HapticManager.shared.selection()
                                gameState.selectedPointIndex = index
                            }
                        }
                        
                        // Moving elements
                        ForEach(gameState.movingElements) { element in
                            MovingElementView(element: element)
                        }
                        
                        // Target zone
                        ForEach(gameState.targetZones) { zone in
                            BalanceTargetView(zone: zone, isReached: gameState.elementsInTargets.contains(zone.id))
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onAppear {
                        gameState.setupGame(size: geometry.size)
                    }
                }
                .opacity(showContent ? 1 : 0)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            gameState.adjustSelectedPoint(by: value.translation)
                        }
                        .onEnded { _ in
                            gameState.commitPointAdjustment()
                        }
                )
                
                // Controls
                gameControls
                    .opacity(showContent ? 1 : 0)
            }
            
            // Result overlay
            if showResult {
                GameResultOverlay(
                    won: won,
                    onContinue: {
                        onComplete(won)
                    },
                    onRetry: {
                        showResult = false
                        gameState.reset()
                    }
                )
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                showContent = true
            }
        }
        .onReceive(gameState.$gameOver) { isOver in
            if isOver {
                won = gameState.elementsInTargets.count >= gameState.requiredElements
                
                if won {
                    HapticManager.shared.success()
                    dataManager.completeLevelForGame(.balanceGrid, difficulty: difficulty)
                } else {
                    HapticManager.shared.error()
                }
                dataManager.recordGamePlayed(game: .balanceGrid, won: won)
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    withAnimation {
                        showResult = true
                    }
                }
            }
        }
    }
    
    private var gameHeader: some View {
        HStack {
            Button(action: {
                HapticManager.shared.lightImpact()
                onBack()
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.softGray)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.lightNavy))
            }
            
            Spacer()
            
            VStack(spacing: 2) {
                Text("Level \(level)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.softGray)
                
                Text(difficulty.rawValue)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.softGray.opacity(0.6))
            }
            
            Spacer()
            
            // Elements counter
            HStack(spacing: 4) {
                Image(systemName: "circle.grid.2x2.fill")
                    .font(.system(size: 14))
                
                Text("\(gameState.elementsInTargets.count)/\(gameState.requiredElements)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            .foregroundColor(.softGold)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.lightNavy))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
    
    private var gameControls: some View {
        VStack(spacing: 16) {
            // Time remaining
            HStack(spacing: 8) {
                Image(systemName: "clock")
                    .font(.system(size: 14))
                    .foregroundColor(.electricCyan)
                
                Text(String(format: "%.1f", max(0, gameState.timeRemaining)))
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundColor(.softGray)
            }
            
            // Instruction
            Text("Tap a balance point, then drag to adjust its influence")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(.softGray.opacity(0.6))
                .multilineTextAlignment(.center)
            
            // Start/Reset button
            if !gameState.isRunning {
                Button(action: {
                    HapticManager.shared.mediumImpact()
                    gameState.startGame()
                }) {
                    Text("Start")
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 40)
            }
        }
        .padding(.vertical, 20)
        .padding(.bottom, 20)
    }
}

// MARK: - Game State
class BalanceGridGameState: ObservableObject {
    @Published var balancePoints: [BalancePoint] = []
    @Published var movingElements: [GridElement] = []
    @Published var targetZones: [BalanceTargetZone] = []
    @Published var selectedPointIndex: Int? = nil
    @Published var elementsInTargets: Set<UUID> = []
    @Published var timeRemaining: Double
    @Published var isRunning = false
    @Published var gameOver = false
    
    let level: Int
    let difficulty: GameDifficulty
    let requiredElements: Int
    private let totalTime: Double
    
    private var gameTimer: Timer?
    private var physicsTimer: Timer?
    private var gameSize: CGSize = .zero
    private var dragStartPosition: CGPoint = .zero
    
    init(level: Int, difficulty: GameDifficulty) {
        self.level = level
        self.difficulty = difficulty
        
        switch difficulty {
        case .easy:
            self.totalTime = 30
            self.requiredElements = min(1 + level / 2, 3)
        case .medium:
            self.totalTime = 25
            self.requiredElements = min(2 + level / 3, 4)
        case .hard:
            self.totalTime = 20
            self.requiredElements = min(2 + level / 2, 5)
        }
        
        self.timeRemaining = totalTime
    }
    
    func setupGame(size: CGSize) {
        guard balancePoints.isEmpty else { return }
        gameSize = size
        
        generateBalancePoints(size: size)
        generateTargetZones(size: size)
        generateMovingElements(size: size)
    }
    
    private func generateBalancePoints(size: CGSize) {
        let pointCount = difficulty == .hard ? 4 : (difficulty == .medium ? 3 : 2)
        
        var points: [BalancePoint] = []
        let spacing = size.width / CGFloat(pointCount + 1)
        
        for i in 0..<pointCount {
            let point = BalancePoint(
                position: CGPoint(x: spacing * CGFloat(i + 1), y: size.height / 2),
                influence: CGPoint(x: 0, y: 0),
                radius: 25,
                maxInfluence: 50
            )
            points.append(point)
        }
        
        balancePoints = points
    }
    
    private func generateTargetZones(size: CGSize) {
        let zoneCount = requiredElements
        var zones: [BalanceTargetZone] = []
        
        let positions: [CGPoint] = [
            CGPoint(x: size.width * 0.2, y: size.height - 80),
            CGPoint(x: size.width * 0.8, y: size.height - 80),
            CGPoint(x: size.width * 0.5, y: size.height - 80),
            CGPoint(x: size.width * 0.35, y: size.height - 80),
            CGPoint(x: size.width * 0.65, y: size.height - 80)
        ]
        
        for i in 0..<min(zoneCount, positions.count) {
            let zone = BalanceTargetZone(
                position: positions[i],
                radius: 35
            )
            zones.append(zone)
        }
        
        targetZones = zones
    }
    
    private func generateMovingElements(size: CGSize) {
        let elementCount = requiredElements + (difficulty == .hard ? 2 : 1)
        var elements: [GridElement] = []
        
        for i in 0..<elementCount {
            let element = GridElement(
                position: CGPoint(
                    x: CGFloat.random(in: 50...(size.width - 50)),
                    y: 80 + CGFloat(i) * 40
                ),
                velocity: CGPoint(
                    x: CGFloat.random(in: -1...1),
                    y: CGFloat.random(in: 0.5...1.5)
                ),
                radius: 12
            )
            elements.append(element)
        }
        
        movingElements = elements
    }
    
    func adjustSelectedPoint(by translation: CGSize) {
        guard let index = selectedPointIndex else { return }
        
        var point = balancePoints[index]
        let newInfluenceX = min(max(translation.width / 3, -point.maxInfluence), point.maxInfluence)
        let newInfluenceY = min(max(translation.height / 3, -point.maxInfluence), point.maxInfluence)
        
        point.influence = CGPoint(x: newInfluenceX, y: newInfluenceY)
        balancePoints[index] = point
    }
    
    func commitPointAdjustment() {
        // Keep the influence as set
    }
    
    func startGame() {
        isRunning = true
        startTimers()
    }
    
    private func startTimers() {
        gameTimer?.invalidate()
        physicsTimer?.invalidate()
        
        // Game timer
        let gTimer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.timeRemaining -= 0.1
                
                if self.timeRemaining <= 0 {
                    self.endGame()
                }
            }
        }
        RunLoop.main.add(gTimer, forMode: .common)
        gameTimer = gTimer
        
        // Physics timer
        let pTimer = Timer(timeInterval: 1/60, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.updatePhysics()
            }
        }
        RunLoop.main.add(pTimer, forMode: .common)
        physicsTimer = pTimer
    }
    
    private func updatePhysics() {
        guard isRunning else { return }
        
        var updatedElements = movingElements
        var newInTargets = elementsInTargets
        
        for i in 0..<updatedElements.count {
            var element = updatedElements[i]
            
            // Apply balance point influences
            for point in balancePoints {
                let dx = element.position.x - point.position.x
                let dy = element.position.y - point.position.y
                let distance = sqrt(dx * dx + dy * dy)
                
                if distance < 150 {
                    let factor = 1 - (distance / 150)
                    element.velocity.x += point.influence.x * factor * 0.02
                    element.velocity.y += point.influence.y * factor * 0.02
                }
            }
            
            // Apply gravity
            element.velocity.y += 0.1
            
            // Apply velocity
            element.position.x += element.velocity.x
            element.position.y += element.velocity.y
            
            // Damping
            element.velocity.x *= 0.99
            element.velocity.y *= 0.99
            
            // Bounce off walls
            if element.position.x < element.radius {
                element.position.x = element.radius
                element.velocity.x *= -0.7
            } else if element.position.x > gameSize.width - element.radius {
                element.position.x = gameSize.width - element.radius
                element.velocity.x *= -0.7
            }
            
            // Bounce off top
            if element.position.y < element.radius {
                element.position.y = element.radius
                element.velocity.y *= -0.7
            }
            
            // Check if element reached bottom (out of play)
            if element.position.y > gameSize.height + 50 {
                // Reset element to top
                element.position = CGPoint(
                    x: CGFloat.random(in: 50...(gameSize.width - 50)),
                    y: -20
                )
                element.velocity = CGPoint(
                    x: CGFloat.random(in: -1...1),
                    y: CGFloat.random(in: 0.5...1.5)
                )
            }
            
            // Check target zones
            for zone in targetZones {
                let dx = element.position.x - zone.position.x
                let dy = element.position.y - zone.position.y
                let distance = sqrt(dx * dx + dy * dy)
                
                if distance < zone.radius + element.radius {
                    if !newInTargets.contains(zone.id) {
                        newInTargets.insert(zone.id)
                        HapticManager.shared.success()
                    }
                    
                    // Slow down in target
                    element.velocity.x *= 0.9
                    element.velocity.y *= 0.9
                }
            }
            
            updatedElements[i] = element
        }
        
        movingElements = updatedElements
        elementsInTargets = newInTargets
        
        // Check win condition
        if newInTargets.count >= requiredElements {
            endGame()
        }
    }
    
    private func endGame() {
        isRunning = false
        gameTimer?.invalidate()
        physicsTimer?.invalidate()
        gameOver = true
    }
    
    func reset() {
        gameTimer?.invalidate()
        physicsTimer?.invalidate()
        
        balancePoints = []
        movingElements = []
        targetZones = []
        elementsInTargets = []
        selectedPointIndex = nil
        timeRemaining = totalTime
        isRunning = false
        gameOver = false
        
        setupGame(size: gameSize)
    }
    
    deinit {
        gameTimer?.invalidate()
        physicsTimer?.invalidate()
    }
}

// MARK: - Models
struct BalancePoint: Identifiable {
    let id = UUID()
    var position: CGPoint
    var influence: CGPoint
    var radius: CGFloat
    var maxInfluence: CGFloat
}

struct GridElement: Identifiable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGPoint
    var radius: CGFloat
}

struct BalanceTargetZone: Identifiable {
    let id = UUID()
    var position: CGPoint
    var radius: CGFloat
}

// MARK: - Views
struct GridBackgroundView: View {
    let size: CGSize
    
    var body: some View {
        GeometryReader { geometry in
            let gridSpacing: CGFloat = 40
            let width = geometry.size.width
            let height = geometry.size.height
            
            ZStack {
                // Vertical lines
                ForEach(0..<Int(width / gridSpacing) + 1, id: \.self) { i in
                    let x = CGFloat(i) * gridSpacing
                    Path { path in
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: height))
                    }
                    .stroke(Color.softGray.opacity(0.1), lineWidth: 1)
                }
                
                // Horizontal lines
                ForEach(0..<Int(height / gridSpacing) + 1, id: \.self) { i in
                    let y = CGFloat(i) * gridSpacing
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: width, y: y))
                    }
                    .stroke(Color.softGray.opacity(0.1), lineWidth: 1)
                }
            }
        }
    }
}

struct BalancePointView: View {
    let point: BalancePoint
    let isSelected: Bool
    
    var body: some View {
        ZStack {
            // Influence indicator
            if point.influence.x != 0 || point.influence.y != 0 {
                Arrow(from: point.position, to: CGPoint(
                    x: point.position.x + point.influence.x,
                    y: point.position.y + point.influence.y
                ))
                .stroke(Color.electricCyan.opacity(0.5), lineWidth: 2)
            }
            
            // Balance point
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.electricCyan,
                            Color.electricCyan.opacity(0.6)
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: point.radius
                    )
                )
                .frame(width: point.radius * 2, height: point.radius * 2)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(isSelected ? 0.8 : 0), lineWidth: 3)
                )
                .shadow(color: Color.electricCyan.opacity(0.4), radius: isSelected ? 12 : 6)
                .position(point.position)
        }
    }
}

struct Arrow: Shape {
    let from: CGPoint
    let to: CGPoint
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: from)
        path.addLine(to: to)
        
        // Arrowhead
        let angle = atan2(to.y - from.y, to.x - from.x)
        let arrowLength: CGFloat = 10
        let arrowAngle: CGFloat = .pi / 6
        
        path.move(to: to)
        path.addLine(to: CGPoint(
            x: to.x - arrowLength * cos(angle - arrowAngle),
            y: to.y - arrowLength * sin(angle - arrowAngle)
        ))
        
        path.move(to: to)
        path.addLine(to: CGPoint(
            x: to.x - arrowLength * cos(angle + arrowAngle),
            y: to.y - arrowLength * sin(angle + arrowAngle)
        ))
        
        return path
    }
}

struct MovingElementView: View {
    let element: GridElement
    
    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [Color.softGold, Color.softGold.opacity(0.7)],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: element.radius
                )
            )
            .frame(width: element.radius * 2, height: element.radius * 2)
            .shadow(color: Color.softGold.opacity(0.3), radius: 4)
            .position(element.position)
    }
}

struct BalanceTargetView: View {
    let zone: BalanceTargetZone
    let isReached: Bool
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(isReached ? Color.softGold : Color.softGold.opacity(0.3), lineWidth: 3)
                .frame(width: zone.radius * 2, height: zone.radius * 2)
            
            Circle()
                .fill(isReached ? Color.softGold.opacity(0.3) : Color.softGold.opacity(0.1))
                .frame(width: zone.radius * 2, height: zone.radius * 2)
            
            if isReached {
                Image(systemName: "checkmark")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.softGold)
            }
        }
        .position(zone.position)
        .scaleEffect(isReached ? 1.1 : 1.0)
        .animation(.spring(response: 0.3), value: isReached)
    }
}

