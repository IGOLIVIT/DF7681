//
//  MomentumShiftGame.swift
//  DF7681
//

import SwiftUI
import Combine

struct MomentumShiftGameView: View {
    @ObservedObject var dataManager: GameDataManager
    let level: Int
    let difficulty: GameDifficulty
    let onComplete: (Bool) -> Void
    let onBack: () -> Void
    
    @StateObject private var gameState: MomentumShiftGameState
    @State private var showContent = false
    @State private var showResult = false
    @State private var won = false
    
    init(dataManager: GameDataManager, level: Int, difficulty: GameDifficulty, onComplete: @escaping (Bool) -> Void, onBack: @escaping () -> Void) {
        self.dataManager = dataManager
        self.level = level
        self.difficulty = difficulty
        self.onComplete = onComplete
        self.onBack = onBack
        self._gameState = StateObject(wrappedValue: MomentumShiftGameState(level: level, difficulty: difficulty))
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
                        // Gates
                        ForEach(Array(gameState.gates.enumerated()), id: \.element.id) { index, gate in
                            GateView(
                                gate: gate,
                                order: index + 1,
                                isPassed: gameState.passedGates.contains(gate.id),
                                isNext: gameState.nextGateIndex == index
                            )
                        }
                        
                        // Player object
                        PlayerObjectView(player: gameState.player)
                        
                        // Trail
                        TrailView(points: gameState.trailPoints)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 20)
                            .onEnded { value in
                                if gameState.impulsesRemaining > 0 && gameState.isRunning {
                                    let direction = CGPoint(
                                        x: value.translation.width,
                                        y: value.translation.height
                                    )
                                    gameState.applyImpulse(direction: direction)
                                }
                            }
                    )
                    .onAppear {
                        gameState.setupGame(size: geometry.size)
                    }
                }
                .opacity(showContent ? 1 : 0)
                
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
                won = gameState.passedGates.count == gameState.gates.count
                
                if won {
                    HapticManager.shared.success()
                    dataManager.completeLevelForGame(.momentumShift, difficulty: difficulty)
                } else {
                    HapticManager.shared.error()
                }
                dataManager.recordGamePlayed(game: .momentumShift, won: won)
                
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
            
            // Gates counter
            HStack(spacing: 4) {
                Image(systemName: "flag.fill")
                    .font(.system(size: 14))
                
                Text("\(gameState.passedGates.count)/\(gameState.gates.count)")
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
            // Impulses remaining
            HStack(spacing: 8) {
                Text("Impulses:")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.softGray.opacity(0.7))
                
                HStack(spacing: 6) {
                    ForEach(0..<gameState.totalImpulses, id: \.self) { index in
                        Circle()
                            .fill(index < gameState.impulsesRemaining ? Color.electricCyan : Color.lightNavy)
                            .frame(width: 14, height: 14)
                    }
                }
            }
            
            // Instruction
            Text("Swipe in any direction to apply impulse")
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
class MomentumShiftGameState: ObservableObject {
    @Published var player: MomentumPlayer
    @Published var gates: [MomentumGate] = []
    @Published var passedGates: Set<UUID> = []
    @Published var trailPoints: [CGPoint] = []
    @Published var impulsesRemaining: Int
    @Published var nextGateIndex: Int = 0
    @Published var isRunning = false
    @Published var gameOver = false
    
    let level: Int
    let difficulty: GameDifficulty
    let totalImpulses: Int
    
    private var physicsTimer: Timer?
    private var gameSize: CGSize = .zero
    private var trailTimer: Timer?
    
    init(level: Int, difficulty: GameDifficulty) {
        self.level = level
        self.difficulty = difficulty
        
        switch difficulty {
        case .easy:
            self.totalImpulses = 8
        case .medium:
            self.totalImpulses = 6
        case .hard:
            self.totalImpulses = 4
        }
        
        self.impulsesRemaining = totalImpulses
        self.player = MomentumPlayer(position: .zero, velocity: .zero, radius: 15)
    }
    
    func setupGame(size: CGSize) {
        guard gates.isEmpty else { return }
        gameSize = size
        
        // Position player at center-left
        player = MomentumPlayer(
            position: CGPoint(x: 60, y: size.height / 2),
            velocity: .zero,
            radius: 15
        )
        
        generateGates(size: size)
    }
    
    private func generateGates(size: CGSize) {
        let gateCount = min(2 + level, difficulty == .hard ? 6 : (difficulty == .medium ? 5 : 4))
        var newGates: [MomentumGate] = []
        
        // Generate gates in a path that requires maneuvering
        let startX: CGFloat = 120
        let endX: CGFloat = size.width - 60
        let xStep = (endX - startX) / CGFloat(gateCount)
        
        for i in 0..<gateCount {
            let x = startX + xStep * CGFloat(i) + CGFloat.random(in: -20...20)
            let y: CGFloat
            
            // Alternate positions to create a challenging path
            if i % 2 == 0 {
                y = CGFloat.random(in: (size.height * 0.25)...(size.height * 0.45))
            } else {
                y = CGFloat.random(in: (size.height * 0.55)...(size.height * 0.75))
            }
            
            let gateWidth: CGFloat = difficulty == .hard ? 50 : (difficulty == .medium ? 60 : 70)
            let rotation = CGFloat.random(in: -20...20)
            
            let gate = MomentumGate(
                position: CGPoint(x: x, y: y),
                width: gateWidth,
                height: 8,
                rotation: rotation
            )
            newGates.append(gate)
        }
        
        gates = newGates
    }
    
    func applyImpulse(direction: CGPoint) {
        guard impulsesRemaining > 0, isRunning else { return }
        
        impulsesRemaining -= 1
        HapticManager.shared.mediumImpact()
        
        // Normalize and apply impulse
        let magnitude = sqrt(direction.x * direction.x + direction.y * direction.y)
        let normalized = CGPoint(x: direction.x / magnitude, y: direction.y / magnitude)
        
        let impulseStrength: CGFloat = difficulty == .hard ? 4 : (difficulty == .medium ? 5 : 6)
        
        player.velocity.x += normalized.x * impulseStrength
        player.velocity.y += normalized.y * impulseStrength
    }
    
    func startGame() {
        isRunning = true
        startPhysics()
        startTrail()
    }
    
    private func startPhysics() {
        physicsTimer?.invalidate()
        let timer = Timer(timeInterval: 1/60, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.updatePhysics()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        physicsTimer = timer
    }
    
    private func startTrail() {
        trailTimer?.invalidate()
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.trailPoints.append(self.player.position)
                
                // Keep trail limited
                if self.trailPoints.count > 30 {
                    self.trailPoints.removeFirst()
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        trailTimer = timer
    }
    
    private func updatePhysics() {
        guard isRunning else { return }
        
        // Apply velocity
        player.position.x += player.velocity.x
        player.position.y += player.velocity.y
        
        // Apply friction
        player.velocity.x *= 0.995
        player.velocity.y *= 0.995
        
        // Bounce off walls
        if player.position.x < player.radius {
            player.position.x = player.radius
            player.velocity.x *= -0.8
        } else if player.position.x > gameSize.width - player.radius {
            player.position.x = gameSize.width - player.radius
            player.velocity.x *= -0.8
        }
        
        if player.position.y < player.radius {
            player.position.y = player.radius
            player.velocity.y *= -0.8
        } else if player.position.y > gameSize.height - player.radius {
            player.position.y = gameSize.height - player.radius
            player.velocity.y *= -0.8
        }
        
        // Check gate collisions (in order)
        if nextGateIndex < gates.count {
            let gate = gates[nextGateIndex]
            
            if isPlayerInGate(gate: gate) {
                if !passedGates.contains(gate.id) {
                    passedGates.insert(gate.id)
                    nextGateIndex += 1
                    HapticManager.shared.success()
                    
                    // Check win condition
                    if passedGates.count == gates.count {
                        endGame()
                    }
                }
            }
        }
        
        // Check lose conditions
        let speed = sqrt(player.velocity.x * player.velocity.x + player.velocity.y * player.velocity.y)
        if speed < 0.1 && impulsesRemaining == 0 && passedGates.count < gates.count {
            // Player stopped without completing
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                guard let self = self else { return }
                if self.isRunning && self.passedGates.count < self.gates.count {
                    self.endGame()
                }
            }
        }
    }
    
    private func isPlayerInGate(gate: MomentumGate) -> Bool {
        // Simple AABB check with rotation consideration
        let dx = player.position.x - gate.position.x
        let dy = player.position.y - gate.position.y
        
        // Rotate point by negative gate rotation
        let angle = -gate.rotation * .pi / 180
        let rotatedX = dx * cos(angle) - dy * sin(angle)
        let rotatedY = dx * sin(angle) + dy * cos(angle)
        
        return abs(rotatedX) < gate.width / 2 + player.radius &&
               abs(rotatedY) < gate.height / 2 + player.radius
    }
    
    private func endGame() {
        isRunning = false
        physicsTimer?.invalidate()
        trailTimer?.invalidate()
        gameOver = true
    }
    
    func reset() {
        physicsTimer?.invalidate()
        trailTimer?.invalidate()
        
        gates = []
        passedGates = []
        trailPoints = []
        impulsesRemaining = totalImpulses
        nextGateIndex = 0
        isRunning = false
        gameOver = false
        
        setupGame(size: gameSize)
    }
    
    deinit {
        physicsTimer?.invalidate()
        trailTimer?.invalidate()
    }
}

// MARK: - Models
struct MomentumPlayer {
    var position: CGPoint
    var velocity: CGPoint
    var radius: CGFloat
}

struct MomentumGate: Identifiable {
    let id = UUID()
    var position: CGPoint
    var width: CGFloat
    var height: CGFloat
    var rotation: CGFloat
}

// MARK: - Views
struct PlayerObjectView: View {
    let player: MomentumPlayer
    
    var body: some View {
        ZStack {
            // Glow effect
            Circle()
                .fill(Color.electricCyan.opacity(0.3))
                .frame(width: player.radius * 3, height: player.radius * 3)
                .blur(radius: 8)
            
            // Main circle
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.electricCyan, Color.electricCyan.opacity(0.7)],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: player.radius
                    )
                )
                .frame(width: player.radius * 2, height: player.radius * 2)
                .shadow(color: Color.electricCyan.opacity(0.5), radius: 6)
        }
        .position(player.position)
    }
}

struct GateView: View {
    let gate: MomentumGate
    let order: Int
    let isPassed: Bool
    let isNext: Bool
    
    var body: some View {
        ZStack {
            // Gate posts
            HStack(spacing: gate.width - 10) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(gateColor)
                    .frame(width: 10, height: 40)
                
                RoundedRectangle(cornerRadius: 4)
                    .fill(gateColor)
                    .frame(width: 10, height: 40)
            }
            
            // Gate number
            Text("\(order)")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(isPassed ? Color.deepNavy : gateColor)
                .padding(6)
                .background(
                    Circle()
                        .fill(isPassed ? Color.softGold : Color.lightNavy)
                )
                .offset(y: -30)
        }
        .rotationEffect(.degrees(gate.rotation))
        .position(gate.position)
        .scaleEffect(isPassed ? 0.9 : (isNext ? 1.1 : 1.0))
        .animation(.spring(response: 0.3), value: isPassed)
        .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: isNext)
    }
    
    private var gateColor: Color {
        if isPassed {
            return Color.softGold
        } else if isNext {
            return Color.electricCyan
        } else {
            return Color.softGray.opacity(0.5)
        }
    }
}

struct TrailView: View {
    let points: [CGPoint]
    
    var body: some View {
        Canvas { context, size in
            guard points.count > 1 else { return }
            
            for i in 1..<points.count {
                let opacity = Double(i) / Double(points.count) * 0.5
                let lineWidth = CGFloat(i) / CGFloat(points.count) * 4
                
                var path = Path()
                path.move(to: points[i - 1])
                path.addLine(to: points[i])
                
                context.stroke(
                    path,
                    with: .color(Color.electricCyan.opacity(opacity)),
                    lineWidth: lineWidth
                )
            }
        }
    }
}

