//
//  Components.swift
//  DF7681
//

import SwiftUI

// MARK: - Color Extensions
extension Color {
    static let deepNavy = Color("DeepNavy")
    static let electricCyan = Color("ElectricCyan")
    static let softGold = Color("SoftGold")
    static let lightNavy = Color("LightNavy")
    static let softGray = Color("SoftGray")
}

// MARK: - Background Gradient
struct AppBackground: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color.deepNavy,
                Color.deepNavy.opacity(0.95),
                Color(red: 0.08, green: 0.12, blue: 0.22)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

// MARK: - Animated Background with Particles
struct AnimatedBackground: View {
    @State private var particles: [Particle] = []
    @State private var animationPhase: CGFloat = 0
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                AppBackground()
                
                // Floating particles
                ForEach(particles) { particle in
                    Circle()
                        .fill(particle.color.opacity(particle.opacity))
                        .frame(width: particle.size, height: particle.size)
                        .blur(radius: particle.blur)
                        .position(
                            x: particle.x + sin(animationPhase + particle.phase) * particle.amplitude,
                            y: particle.y + cos(animationPhase + particle.phase) * particle.amplitude * 0.5
                        )
                }
                
                // Subtle gradient overlay
                RadialGradient(
                    colors: [
                        Color.electricCyan.opacity(0.05),
                        Color.clear
                    ],
                    center: .topTrailing,
                    startRadius: 100,
                    endRadius: 400
                )
                
                RadialGradient(
                    colors: [
                        Color.softGold.opacity(0.03),
                        Color.clear
                    ],
                    center: .bottomLeading,
                    startRadius: 50,
                    endRadius: 300
                )
            }
            .onAppear {
                generateParticles(in: geometry.size)
                withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                    animationPhase = .pi * 2
                }
            }
        }
    }
    
    private func generateParticles(in size: CGSize) {
        particles = (0..<30).map { _ in
            Particle(
                x: CGFloat.random(in: 0...size.width),
                y: CGFloat.random(in: 0...size.height),
                size: CGFloat.random(in: 2...8),
                opacity: Double.random(in: 0.1...0.4),
                color: [Color.electricCyan, Color.softGold, Color.softGray].randomElement()!,
                phase: CGFloat.random(in: 0...(.pi * 2)),
                amplitude: CGFloat.random(in: 10...40),
                blur: CGFloat.random(in: 0...2)
            )
        }
    }
}

struct Particle: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var size: CGFloat
    var opacity: Double
    var color: Color
    var phase: CGFloat
    var amplitude: CGFloat
    var blur: CGFloat
}

// MARK: - Primary Button Style
struct PrimaryButtonStyle: ButtonStyle {
    var isEnabled: Bool = true
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .foregroundColor(Color.deepNavy)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isEnabled ? Color.electricCyan : Color.electricCyan.opacity(0.5))
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Secondary Button Style
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .foregroundColor(Color.softGray)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.lightNavy)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.softGray.opacity(0.2), lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Card View
struct CardView<Content: View>: View {
    let content: Content
    var padding: CGFloat = 20
    
    init(padding: CGFloat = 20, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.lightNavy.opacity(0.8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(
                                LinearGradient(
                                    colors: [Color.softGray.opacity(0.15), Color.clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
    }
}

// MARK: - Game Card View
struct GameCardView: View {
    let game: GameType
    let progress: GameProgress
    let onTap: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: game.iconName)
                        .font(.system(size: 28))
                        .foregroundColor(.electricCyan)
                    
                    Spacer()
                    
                    // Progress indicator
                    ZStack {
                        Circle()
                            .stroke(Color.softGray.opacity(0.2), lineWidth: 3)
                        
                        Circle()
                            .trim(from: 0, to: progressPercentage)
                            .stroke(Color.softGold, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 36, height: 36)
                    .overlay(
                        Text("\(Int(progressPercentage * 100))%")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundColor(.softGray)
                    )
                }
                
                Text(game.rawValue)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.softGray)
                
                Text(game.description)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(.softGray.opacity(0.7))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                
                HStack(spacing: 8) {
                    ForEach(GameDifficulty.allCases, id: \.self) { difficulty in
                        DifficultyBadge(
                            difficulty: difficulty,
                            isUnlocked: isDifficultyUnlocked(difficulty),
                            isCompleted: isDifficultyCompleted(difficulty)
                        )
                    }
                    
                    Spacer()
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.lightNavy.opacity(0.9))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(
                                LinearGradient(
                                    colors: [Color.electricCyan.opacity(0.3), Color.softGold.opacity(0.1)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
            .scaleEffect(isPressed ? 0.98 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isPressed = true
                    }
                }
                .onEnded { _ in
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isPressed = false
                    }
                }
        )
    }
    
    private var progressPercentage: CGFloat {
        var total = 0
        var completed = 0
        
        for difficulty in GameDifficulty.allCases {
            total += difficulty.levelCount
            completed += progress.levelsCompleted[difficulty] ?? 0
        }
        
        return total > 0 ? CGFloat(completed) / CGFloat(total) : 0
    }
    
    private func isDifficultyUnlocked(_ difficulty: GameDifficulty) -> Bool {
        switch difficulty {
        case .easy:
            return true
        case .medium:
            return (progress.levelsCompleted[.easy] ?? 0) >= 3
        case .hard:
            return (progress.levelsCompleted[.medium] ?? 0) >= 4
        }
    }
    
    private func isDifficultyCompleted(_ difficulty: GameDifficulty) -> Bool {
        return (progress.levelsCompleted[difficulty] ?? 0) >= difficulty.levelCount
    }
}

// MARK: - Difficulty Badge
struct DifficultyBadge: View {
    let difficulty: GameDifficulty
    let isUnlocked: Bool
    let isCompleted: Bool
    
    var body: some View {
        HStack(spacing: 4) {
            if !isUnlocked {
                Image(systemName: "lock.fill")
                    .font(.system(size: 8))
            } else if isCompleted {
                Image(systemName: "checkmark")
                    .font(.system(size: 8, weight: .bold))
            }
            
            Text(difficulty.rawValue)
                .font(.system(size: 11, weight: .medium, design: .rounded))
        }
        .foregroundColor(badgeTextColor)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(badgeBackgroundColor)
        )
    }
    
    private var badgeTextColor: Color {
        if isCompleted {
            return Color.deepNavy
        } else if isUnlocked {
            return Color.softGray
        } else {
            return Color.softGray.opacity(0.5)
        }
    }
    
    private var badgeBackgroundColor: Color {
        if isCompleted {
            return Color.softGold
        } else if isUnlocked {
            return Color.lightNavy
        } else {
            return Color.lightNavy.opacity(0.5)
        }
    }
}

// MARK: - Progress Ring
struct ProgressRing: View {
    let progress: Double
    let lineWidth: CGFloat
    let size: CGFloat
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.softGray.opacity(0.2), lineWidth: lineWidth)
            
            Circle()
                .trim(from: 0, to: CGFloat(min(progress, 1.0)))
                .stroke(
                    LinearGradient(
                        colors: [Color.electricCyan, Color.softGold],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.5), value: progress)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(.electricCyan)
            
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.softGray)
            
            Text(title)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.softGray.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.lightNavy.opacity(0.8))
        )
    }
}

// MARK: - Level Button
struct LevelButton: View {
    let level: Int
    let isUnlocked: Bool
    let isCompleted: Bool
    let isCurrent: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(backgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(borderColor, lineWidth: isCurrent ? 2 : 0)
                    )
                
                if isUnlocked {
                    if isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.deepNavy)
                    } else {
                        Text("\(level)")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(isCurrent ? .deepNavy : .softGray)
                    }
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.softGray.opacity(0.5))
                }
            }
            .frame(width: 50, height: 50)
        }
        .disabled(!isUnlocked)
    }
    
    private var backgroundColor: Color {
        if isCompleted {
            return Color.softGold
        } else if isCurrent {
            return Color.electricCyan
        } else if isUnlocked {
            return Color.lightNavy
        } else {
            return Color.lightNavy.opacity(0.5)
        }
    }
    
    private var borderColor: Color {
        return isCurrent ? Color.electricCyan : Color.clear
    }
}

// MARK: - Haptic Feedback
class HapticManager {
    static let shared = HapticManager()
    
    private init() {}
    
    func lightImpact() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
    
    func mediumImpact() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }
    
    func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
    
    func error() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }
    
    func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
}

