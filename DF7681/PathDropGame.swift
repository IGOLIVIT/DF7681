//
//  PathDropGame.swift
//  DF7681
//

import SwiftUI
import Combine

struct PathDropGameView: View {
    @ObservedObject var dataManager: GameDataManager
    let level: Int
    let difficulty: GameDifficulty
    let onComplete: (Bool) -> Void
    let onBack: () -> Void
    
    @StateObject private var gameState: PathDropGameState
    @State private var showContent = false
    @State private var showResult = false
    @State private var won = false
    
    init(dataManager: GameDataManager, level: Int, difficulty: GameDifficulty, onComplete: @escaping (Bool) -> Void, onBack: @escaping () -> Void) {
        self.dataManager = dataManager
        self.level = level
        self.difficulty = difficulty
        self.onComplete = onComplete
        self.onBack = onBack
        self._gameState = StateObject(wrappedValue: PathDropGameState(level: level, difficulty: difficulty))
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
                        // Pegs
                        ForEach(gameState.pegs) { peg in
                            PegView(peg: peg, isMoving: gameState.movingPegs)
                        }
                        
                        // Target zones
                        ForEach(gameState.targets) { target in
                            TargetZoneView(target: target, isHit: gameState.hitTargets.contains(target.id))
                        }
                        
                        // Falling ball
                        if let ball = gameState.ball {
                            BallView(ball: ball)
                        }
                        
                        // Drop indicator
                        if !gameState.isDropping && gameState.dropsRemaining > 0 {
                            DropIndicator(xPosition: gameState.dropX, maxWidth: geometry.size.width)
                                .gesture(
                                    DragGesture()
                                        .onChanged { value in
                                            gameState.dropX = min(max(value.location.x, 30), geometry.size.width - 30)
                                        }
                                )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.deepNavy)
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
                won = gameState.hitTargets.count >= gameState.requiredHits
                
                if won {
                    HapticManager.shared.success()
                    dataManager.completeLevelForGame(.pathDrop, difficulty: difficulty)
                } else {
                    HapticManager.shared.error()
                }
                dataManager.recordGamePlayed(game: .pathDrop, won: won)
                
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
            
            // Score/Hits indicator
            HStack(spacing: 4) {
                Image(systemName: "target")
                    .font(.system(size: 14))
                
                Text("\(gameState.hitTargets.count)/\(gameState.requiredHits)")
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
            // Drops remaining
            HStack(spacing: 8) {
                ForEach(0..<gameState.totalDrops, id: \.self) { index in
                    Circle()
                        .fill(index < gameState.dropsRemaining ? Color.electricCyan : Color.lightNavy)
                        .frame(width: 12, height: 12)
                }
            }
            
            // Drop button
            Button(action: {
                if gameState.dropsRemaining > 0 && !gameState.isDropping {
                    HapticManager.shared.mediumImpact()
                    gameState.dropBall()
                }
            }) {
                Text(gameState.dropsRemaining > 0 ? "Drop" : "No Drops Left")
            }
            .buttonStyle(PrimaryButtonStyle(isEnabled: gameState.dropsRemaining > 0 && !gameState.isDropping))
            .disabled(gameState.dropsRemaining == 0 || gameState.isDropping)
            .padding(.horizontal, 40)
        }
        .padding(.vertical, 20)
        .padding(.bottom, 20)
    }
}

// MARK: - Game State
class PathDropGameState: ObservableObject {
    @Published var pegs: [Peg] = []
    @Published var targets: [TargetZone] = []
    @Published var ball: Ball?
    @Published var dropX: CGFloat = 0
    @Published var isDropping = false
    @Published var dropsRemaining: Int
    @Published var hitTargets: Set<UUID> = []
    @Published var gameOver = false
    @Published var movingPegs = false
    
    let level: Int
    let difficulty: GameDifficulty
    let totalDrops: Int
    let requiredHits: Int
    
    private var displayLink: CADisplayLink?
    private var gameSize: CGSize = .zero
    
    init(level: Int, difficulty: GameDifficulty) {
        self.level = level
        self.difficulty = difficulty
        
        // Configure based on difficulty and level
        switch difficulty {
        case .easy:
            self.totalDrops = 5
            self.requiredHits = min(1 + level / 2, 3)
        case .medium:
            self.totalDrops = 4
            self.requiredHits = min(2 + level / 3, 4)
            self.movingPegs = level >= 4
        case .hard:
            self.totalDrops = 3
            self.requiredHits = min(2 + level / 2, 5)
            self.movingPegs = true
        }
        
        self.dropsRemaining = totalDrops
    }
    
    func setupGame(size: CGSize) {
        guard pegs.isEmpty else { return }
        gameSize = size
        dropX = size.width / 2
        
        generatePegs(size: size)
        generateTargets(size: size)
    }
    
    private func generatePegs(size: CGSize) {
        var newPegs: [Peg] = []
        
        let rows = 6 + (difficulty == .hard ? 2 : (difficulty == .medium ? 1 : 0))
        let pegSpacing: CGFloat = 50
        let startY: CGFloat = 80
        
        for row in 0..<rows {
            let pegsInRow = row % 2 == 0 ? 5 : 4
            let rowWidth = CGFloat(pegsInRow - 1) * pegSpacing
            let startX = (size.width - rowWidth) / 2
            
            for col in 0..<pegsInRow {
                let x = startX + CGFloat(col) * pegSpacing
                let y = startY + CGFloat(row) * 50
                
                let peg = Peg(
                    position: CGPoint(x: x, y: y),
                    basePosition: CGPoint(x: x, y: y),
                    radius: 8,
                    isMoving: movingPegs && row % 3 == 0
                )
                newPegs.append(peg)
            }
        }
        
        pegs = newPegs
        
        // Start peg animation if needed
        if movingPegs {
            startPegAnimation()
        }
    }
    
    private func generateTargets(size: CGSize) {
        var newTargets: [TargetZone] = []
        
        let targetCount = difficulty == .hard ? 5 : (difficulty == .medium ? 4 : 3)
        let spacing = size.width / CGFloat(targetCount + 1)
        let y = size.height - 60
        
        for i in 0..<targetCount {
            let target = TargetZone(
                position: CGPoint(x: spacing * CGFloat(i + 1), y: y),
                width: 40,
                height: 30,
                points: i == targetCount / 2 ? 2 : 1
            )
            newTargets.append(target)
        }
        
        targets = newTargets
    }
    
    private var pegAnimationPhase: CGFloat = 0
    private var pegTimer: Timer?
    
    private func startPegAnimation() {
        pegTimer?.invalidate()
        let timer = Timer(timeInterval: 1/60, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.pegAnimationPhase += 0.03
                
                for i in 0..<self.pegs.count {
                    if self.pegs[i].isMoving {
                        let offset = sin(self.pegAnimationPhase + CGFloat(i) * 0.5) * 15
                        self.pegs[i].position.x = self.pegs[i].basePosition.x + offset
                    }
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        pegTimer = timer
    }
    
    func dropBall() {
        guard dropsRemaining > 0, !isDropping else { return }
        
        isDropping = true
        dropsRemaining -= 1
        
        ball = Ball(position: CGPoint(x: dropX, y: 30), velocity: .zero, radius: 10)
        
        startPhysicsSimulation()
    }
    
    private func startPhysicsSimulation() {
        displayLink = CADisplayLink(target: self, selector: #selector(updatePhysics))
        displayLink?.add(to: .main, forMode: .common)
    }
    
    @objc private func updatePhysics() {
        guard var currentBall = ball else { return }
        
        // Apply gravity
        currentBall.velocity.y += 0.5
        
        // Apply velocity
        currentBall.position.x += currentBall.velocity.x
        currentBall.position.y += currentBall.velocity.y
        
        // Bounce off walls
        if currentBall.position.x < currentBall.radius {
            currentBall.position.x = currentBall.radius
            currentBall.velocity.x *= -0.7
        } else if currentBall.position.x > gameSize.width - currentBall.radius {
            currentBall.position.x = gameSize.width - currentBall.radius
            currentBall.velocity.x *= -0.7
        }
        
        // Check peg collisions
        for peg in pegs {
            let dx = currentBall.position.x - peg.position.x
            let dy = currentBall.position.y - peg.position.y
            let distance = sqrt(dx * dx + dy * dy)
            let minDist = currentBall.radius + peg.radius
            
            if distance < minDist {
                // Collision detected
                let angle = atan2(dy, dx)
                let speed = sqrt(currentBall.velocity.x * currentBall.velocity.x + currentBall.velocity.y * currentBall.velocity.y)
                
                // Add some randomness for natural bouncing
                let randomAngle = angle + CGFloat.random(in: -0.3...0.3)
                
                currentBall.velocity.x = cos(randomAngle) * speed * 0.7
                currentBall.velocity.y = sin(randomAngle) * speed * 0.7
                
                // Push ball out of peg
                currentBall.position.x = peg.position.x + cos(angle) * minDist
                currentBall.position.y = peg.position.y + sin(angle) * minDist
                
                HapticManager.shared.lightImpact()
            }
        }
        
        // Check target collisions
        for target in targets {
            if !hitTargets.contains(target.id) {
                let inX = abs(currentBall.position.x - target.position.x) < target.width / 2
                let inY = abs(currentBall.position.y - target.position.y) < target.height / 2
                
                if inX && inY {
                    hitTargets.insert(target.id)
                    HapticManager.shared.success()
                }
            }
        }
        
        ball = currentBall
        
        // Check if ball is out of bounds
        if currentBall.position.y > gameSize.height + 50 {
            displayLink?.invalidate()
            displayLink = nil
            ball = nil
            isDropping = false
            
            // Check game over conditions
            if dropsRemaining == 0 || hitTargets.count >= requiredHits {
                gameOver = true
            }
        }
    }
    
    func reset() {
        displayLink?.invalidate()
        displayLink = nil
        pegTimer?.invalidate()
        pegTimer = nil
        
        ball = nil
        hitTargets = []
        dropsRemaining = totalDrops
        isDropping = false
        gameOver = false
        pegs = []
        targets = []
        
        setupGame(size: gameSize)
    }
    
    deinit {
        displayLink?.invalidate()
        pegTimer?.invalidate()
    }
}

// MARK: - Models
struct Peg: Identifiable {
    let id = UUID()
    var position: CGPoint
    var basePosition: CGPoint
    var radius: CGFloat
    var isMoving: Bool
}

struct TargetZone: Identifiable {
    let id = UUID()
    var position: CGPoint
    var width: CGFloat
    var height: CGFloat
    var points: Int
}

struct Ball: Identifiable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGPoint
    var radius: CGFloat
}

// MARK: - Views
struct PegView: View {
    let peg: Peg
    let isMoving: Bool
    
    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [Color.softGray.opacity(0.6), Color.softGray.opacity(0.3)],
                    center: .center,
                    startRadius: 0,
                    endRadius: peg.radius
                )
            )
            .frame(width: peg.radius * 2, height: peg.radius * 2)
            .position(peg.position)
    }
}

struct TargetZoneView: View {
    let target: TargetZone
    let isHit: Bool
    
    var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(isHit ? Color.softGold : Color.softGold.opacity(0.3))
            .frame(width: target.width, height: target.height)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.softGold, lineWidth: 2)
            )
            .position(target.position)
            .scaleEffect(isHit ? 1.1 : 1.0)
            .animation(.spring(response: 0.3), value: isHit)
    }
}

struct BallView: View {
    let ball: Ball
    
    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [Color.electricCyan, Color.electricCyan.opacity(0.6)],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: ball.radius
                )
            )
            .frame(width: ball.radius * 2, height: ball.radius * 2)
            .shadow(color: Color.electricCyan.opacity(0.5), radius: 8)
            .position(ball.position)
    }
}

struct DropIndicator: View {
    let xPosition: CGFloat
    let maxWidth: CGFloat
    
    var body: some View {
        VStack(spacing: 4) {
            // Arrow
            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 20))
                .foregroundColor(.electricCyan)
            
            // Dashed line
            Rectangle()
                .fill(Color.electricCyan.opacity(0.3))
                .frame(width: 2, height: 50)
        }
        .position(x: xPosition, y: 40)
    }
}

// MARK: - Game Result Overlay
struct GameResultOverlay: View {
    let won: Bool
    let onContinue: () -> Void
    let onRetry: () -> Void
    
    @State private var showContent = false
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Icon
                ZStack {
                    Circle()
                        .fill(won ? Color.softGold.opacity(0.2) : Color.red.opacity(0.2))
                        .frame(width: 100, height: 100)
                    
                    Image(systemName: won ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.system(size: 50))
                        .foregroundColor(won ? .softGold : .red)
                }
                .scaleEffect(showContent ? 1 : 0.5)
                .opacity(showContent ? 1 : 0)
                
                VStack(spacing: 8) {
                    Text(won ? "Level Complete!" : "Try Again")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(.softGray)
                    
                    Text(won ? "Great timing and prediction!" : "You ran out of drops")
                        .font(.system(size: 15, weight: .regular, design: .rounded))
                        .foregroundColor(.softGray.opacity(0.7))
                }
                .opacity(showContent ? 1 : 0)
                .offset(y: showContent ? 0 : 20)
                
                VStack(spacing: 12) {
                    if won {
                        Button(action: onContinue) {
                            Text("Continue")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    } else {
                        Button(action: onRetry) {
                            Text("Retry Level")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        
                        Button(action: onContinue) {
                            Text("Back to Levels")
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                }
                .padding(.horizontal, 40)
                .opacity(showContent ? 1 : 0)
                .offset(y: showContent ? 0 : 20)
            }
            .padding(32)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                showContent = true
            }
        }
    }
}

