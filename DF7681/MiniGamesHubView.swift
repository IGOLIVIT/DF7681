//
//  MiniGamesHubView.swift
//  DF7681
//

import SwiftUI

struct MiniGamesHubView: View {
    @ObservedObject var dataManager: GameDataManager
    @State private var showContent = false
    
    let onBack: () -> Void
    let onSelectGame: (GameType) -> Void
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            VStack(spacing: 0) {
                // Header
                headerSection
                    .opacity(showContent ? 1 : 0)
                    .offset(y: showContent ? 0 : -20)
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 20) {
                        ForEach(GameType.allCases, id: \.self) { game in
                            GameCardView(
                                game: game,
                                progress: dataManager.getProgress(for: game),
                                onTap: {
                                    HapticManager.shared.lightImpact()
                                    onSelectGame(game)
                                }
                            )
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 20)
                            .animation(
                                .easeOut(duration: 0.5).delay(Double(GameType.allCases.firstIndex(of: game) ?? 0) * 0.1),
                                value: showContent
                            )
                        }
                        
                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                showContent = true
            }
        }
    }
    
    private var headerSection: some View {
        HStack {
            Button(action: {
                HapticManager.shared.lightImpact()
                onBack()
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                    
                    Text("Back")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                }
                .foregroundColor(.electricCyan)
            }
            
            Spacer()
            
            Text("Mini-Games")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.softGray)
            
            Spacer()
            
            // Invisible spacer for balance
            HStack(spacing: 8) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                
                Text("Back")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
            }
            .opacity(0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
}

// MARK: - Game Detail View (Level Selection)
struct GameDetailView: View {
    @ObservedObject var dataManager: GameDataManager
    let game: GameType
    @State private var selectedDifficulty: GameDifficulty = .easy
    @State private var showContent = false
    
    let onBack: () -> Void
    let onStartLevel: (Int, GameDifficulty) -> Void
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            VStack(spacing: 0) {
                // Header
                headerSection
                    .opacity(showContent ? 1 : 0)
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Game info card
                        gameInfoCard
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 20)
                        
                        // Difficulty selector
                        difficultySelector
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 20)
                        
                        // Levels grid
                        levelsSection
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 20)
                        
                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }
            }
        }
        .onAppear {
            // Set initial difficulty to highest unlocked
            let progress = dataManager.getProgress(for: game)
            selectedDifficulty = progress.highestDifficulty
            
            withAnimation(.easeOut(duration: 0.5)) {
                showContent = true
            }
        }
    }
    
    private var headerSection: some View {
        HStack {
            Button(action: {
                HapticManager.shared.lightImpact()
                onBack()
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                    
                    Text("Back")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                }
                .foregroundColor(.electricCyan)
            }
            
            Spacer()
            
            Text(game.rawValue)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.softGray)
            
            Spacer()
            
            // Invisible spacer for balance
            HStack(spacing: 8) {
                Image(systemName: "chevron.left")
                Text("Back")
            }
            .opacity(0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
    
    private var gameInfoCard: some View {
        CardView {
            VStack(spacing: 16) {
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.electricCyan.opacity(0.3), Color.electricCyan.opacity(0.1)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 64, height: 64)
                        
                        Image(systemName: game.iconName)
                            .font(.system(size: 28))
                            .foregroundColor(.electricCyan)
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text(game.rawValue)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundColor(.softGray)
                        
                        Text(game.description)
                            .font(.system(size: 13, weight: .regular, design: .rounded))
                            .foregroundColor(.softGray.opacity(0.7))
                            .lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    
                    Spacer()
                }
                
                // Stats row
                HStack(spacing: 20) {
                    statItem(
                        title: "Played",
                        value: "\(dataManager.getProgress(for: game).gamesPlayed)"
                    )
                    
                    Divider()
                        .background(Color.softGray.opacity(0.2))
                        .frame(height: 30)
                    
                    statItem(
                        title: "Completed",
                        value: "\(dataManager.getProgress(for: game).totalLevelsCompleted)"
                    )
                    
                    Divider()
                        .background(Color.softGray.opacity(0.2))
                        .frame(height: 30)
                    
                    statItem(
                        title: "Success",
                        value: String(format: "%.0f%%", dataManager.getProgress(for: game).successRate)
                    )
                }
            }
        }
    }
    
    private func statItem(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.electricCyan)
            
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.softGray.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
    }
    
    private var difficultySelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Difficulty")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.softGray)
            
            HStack(spacing: 12) {
                ForEach(GameDifficulty.allCases, id: \.self) { difficulty in
                    let isUnlocked = isDifficultyUnlocked(difficulty)
                    
                    Button(action: {
                        if isUnlocked {
                            HapticManager.shared.selection()
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedDifficulty = difficulty
                            }
                        }
                    }) {
                        HStack(spacing: 6) {
                            if !isUnlocked {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 10))
                            }
                            
                            Text(difficulty.rawValue)
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(difficultyTextColor(difficulty, isUnlocked: isUnlocked))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(difficultyBackgroundColor(difficulty, isUnlocked: isUnlocked))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(
                                            selectedDifficulty == difficulty && isUnlocked ?
                                                Color.electricCyan : Color.clear,
                                            lineWidth: 2
                                        )
                                )
                        )
                    }
                    .disabled(!isUnlocked)
                }
            }
        }
    }
    
    private func isDifficultyUnlocked(_ difficulty: GameDifficulty) -> Bool {
        let progress = dataManager.getProgress(for: game)
        switch difficulty {
        case .easy:
            return true
        case .medium:
            return (progress.levelsCompleted[.easy] ?? 0) >= 3
        case .hard:
            return (progress.levelsCompleted[.medium] ?? 0) >= 4
        }
    }
    
    private func difficultyTextColor(_ difficulty: GameDifficulty, isUnlocked: Bool) -> Color {
        if !isUnlocked {
            return Color.softGray.opacity(0.4)
        }
        return selectedDifficulty == difficulty ? Color.deepNavy : Color.softGray
    }
    
    private func difficultyBackgroundColor(_ difficulty: GameDifficulty, isUnlocked: Bool) -> Color {
        if !isUnlocked {
            return Color.lightNavy.opacity(0.5)
        }
        return selectedDifficulty == difficulty ? Color.electricCyan : Color.lightNavy
    }
    
    private var levelsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Levels")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(.softGray)
                
                Spacer()
                
                Text("\(dataManager.getCompletedLevels(for: game, difficulty: selectedDifficulty))/\(selectedDifficulty.levelCount)")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.softGold)
            }
            
            let columns = [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ]
            
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(1...selectedDifficulty.levelCount, id: \.self) { level in
                    let isUnlocked = dataManager.isLevelUnlocked(game: game, level: level, difficulty: selectedDifficulty)
                    let isCompleted = level <= dataManager.getCompletedLevels(for: game, difficulty: selectedDifficulty)
                    let isCurrent = level == dataManager.getCurrentLevel(for: game, difficulty: selectedDifficulty)
                    
                    LevelButton(
                        level: level,
                        isUnlocked: isUnlocked,
                        isCompleted: isCompleted,
                        isCurrent: isCurrent && !isCompleted
                    ) {
                        HapticManager.shared.mediumImpact()
                        onStartLevel(level, selectedDifficulty)
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.lightNavy.opacity(0.6))
            )
        }
    }
}


