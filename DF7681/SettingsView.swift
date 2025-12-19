//
//  SettingsView.swift
//  DF7681
//

import SwiftUI

struct SettingsView: View {
    @ObservedObject var dataManager: GameDataManager
    @State private var showContent = false
    @State private var showResetConfirmation = false
    
    let onBack: () -> Void
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            VStack(spacing: 0) {
                // Header
                headerSection
                    .opacity(showContent ? 1 : 0)
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Statistics Section
                        statisticsSection
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 20)
                        
                        // Game breakdown
                        gameBreakdownSection
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 20)
                        
                        // Reset Progress
                        resetSection
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 20)
                        
                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }
            }
            
            // Reset confirmation dialog
            if showResetConfirmation {
                resetConfirmationOverlay
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                showContent = true
            }
        }
    }
    
    // MARK: - Header Section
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
            
            Text("Statistics")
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
    
    // MARK: - Statistics Section
    private var statisticsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Your Progress")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.softGray)
            
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                StatCard(
                    title: "Games Played",
                    value: "\(dataManager.statistics.totalGamesPlayed)",
                    icon: "gamecontroller.fill"
                )
                
                StatCard(
                    title: "Levels Done",
                    value: "\(dataManager.statistics.totalLevelsCompleted)",
                    icon: "flag.fill"
                )
                
                StatCard(
                    title: "Success Rate",
                    value: String(format: "%.0f%%", dataManager.statistics.overallSuccessRate),
                    icon: "chart.line.uptrend.xyaxis"
                )
                
                StatCard(
                    title: "Best Difficulty",
                    value: dataManager.statistics.highestDifficultyUnlocked.rawValue,
                    icon: "star.fill"
                )
            }
        }
    }
    
    // MARK: - Game Breakdown Section
    private var gameBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Game Details")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.softGray)
            
            VStack(spacing: 12) {
                ForEach(GameType.allCases, id: \.self) { game in
                    gameStatRow(for: game)
                }
            }
        }
    }
    
    private func gameStatRow(for game: GameType) -> some View {
        let progress = dataManager.getProgress(for: game)
        
        return CardView(padding: 16) {
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: game.iconName)
                        .font(.system(size: 20))
                        .foregroundColor(.electricCyan)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.lightNavy))
                    
                    Text(game.rawValue)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.softGray)
                    
                    Spacer()
                    
                    // Progress percentage
                    let percentage = calculateGameProgress(progress)
                    Text(String(format: "%.0f%%", percentage * 100))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.softGold)
                }
                
                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.lightNavy)
                            .frame(height: 6)
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                LinearGradient(
                                    colors: [Color.electricCyan, Color.softGold],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geometry.size.width * calculateGameProgress(progress), height: 6)
                    }
                }
                .frame(height: 6)
                
                // Stats row
                HStack {
                    miniStat(title: "Played", value: "\(progress.gamesPlayed)")
                    Spacer()
                    miniStat(title: "Won", value: "\(progress.gamesWon)")
                    Spacer()
                    miniStat(title: "Levels", value: "\(progress.totalLevelsCompleted)")
                }
            }
        }
    }
    
    private func calculateGameProgress(_ progress: GameProgress) -> CGFloat {
        var total = 0
        var completed = 0
        
        for difficulty in GameDifficulty.allCases {
            total += difficulty.levelCount
            completed += progress.levelsCompleted[difficulty] ?? 0
        }
        
        return total > 0 ? CGFloat(completed) / CGFloat(total) : 0
    }
    
    private func miniStat(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(.softGray)
            
            Text(title)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundColor(.softGray.opacity(0.6))
        }
    }
    
    // MARK: - Reset Section
    private var resetSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Data Management")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.softGray)
            
            Button(action: {
                HapticManager.shared.lightImpact()
                withAnimation {
                    showResetConfirmation = true
                }
            }) {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16))
                    
                    Text("Reset Progress")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                }
                .foregroundColor(.red.opacity(0.9))
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.red.opacity(0.1))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.red.opacity(0.3), lineWidth: 1)
                        )
                )
            }
        }
    }
    
    // MARK: - Reset Confirmation Overlay
    private var resetConfirmationOverlay: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation {
                        showResetConfirmation = false
                    }
                }
            
            VStack(spacing: 24) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.red.opacity(0.2))
                        .frame(width: 80, height: 80)
                    
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 36))
                        .foregroundColor(.red)
                }
                
                VStack(spacing: 8) {
                    Text("Reset Progress?")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.softGray)
                    
                    Text("This will delete all your game data, statistics, and level progress. This action cannot be undone.")
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundColor(.softGray.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                VStack(spacing: 12) {
                    Button(action: {
                        HapticManager.shared.error()
                        dataManager.resetProgress()
                        withAnimation {
                            showResetConfirmation = false
                        }
                    }) {
                        Text("Reset All Data")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color.red)
                            )
                    }
                    
                    Button(action: {
                        withAnimation {
                            showResetConfirmation = false
                        }
                    }) {
                        Text("Cancel")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundColor(.softGray)
                    }
                }
                .padding(.horizontal, 24)
            }
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.deepNavy)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(Color.softGray.opacity(0.2), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 40)
        }
    }
}


