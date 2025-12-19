//
//  HomeView.swift
//  DF7681
//

import SwiftUI

struct HomeView: View {
    @ObservedObject var dataManager: GameDataManager
    @State private var showContent = false
    @State private var animationPhase: CGFloat = 0
    
    let onNavigateToGames: () -> Void
    let onNavigateToSettings: () -> Void
    let onSelectGame: (GameType) -> Void
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 24) {
                    // Header with settings
                    headerSection
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : -20)
                    
                    // Progress overview
                    progressSection
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : 20)
                    
                    // Recently played
                    if let lastGame = dataManager.statistics.lastPlayedGame {
                        recentlyPlayedSection(game: lastGame)
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 20)
                    }
                    
                    // Quick access to games
                    quickAccessSection
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : 20)
                    
                    // All games button
                    allGamesButton
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : 20)
                    
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                showContent = true
            }
            withAnimation(.linear(duration: 15).repeatForever(autoreverses: false)) {
                animationPhase = .pi * 2
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Welcome Back")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.softGray.opacity(0.6))
                
                Text("Your Journey")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.softGray)
            }
            
            Spacer()
            
            Button(action: {
                HapticManager.shared.lightImpact()
                onNavigateToSettings()
            }) {
                ZStack {
                    Circle()
                        .fill(Color.lightNavy)
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.softGray)
                }
            }
        }
    }
    
    // MARK: - Progress Section
    private var progressSection: some View {
        CardView {
            HStack(spacing: 20) {
                // Progress ring
                ZStack {
                    ProgressRing(
                        progress: dataManager.getOverallProgress(),
                        lineWidth: 8,
                        size: 80
                    )
                    
                    VStack(spacing: 2) {
                        Text("\(Int(dataManager.getOverallProgress() * 100))%")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.softGray)
                        
                        Text("Complete")
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundColor(.softGray.opacity(0.6))
                    }
                }
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Overall Progress")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.softGray)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        progressRow(
                            title: "Levels Completed",
                            value: "\(dataManager.statistics.totalLevelsCompleted)"
                        )
                        
                        progressRow(
                            title: "Games Played",
                            value: "\(dataManager.statistics.totalGamesPlayed)"
                        )
                        
                        progressRow(
                            title: "Success Rate",
                            value: String(format: "%.0f%%", dataManager.statistics.overallSuccessRate)
                        )
                    }
                }
                
                Spacer()
            }
        }
    }
    
    private func progressRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundColor(.softGray.opacity(0.6))
            
            Spacer()
            
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(.electricCyan)
        }
    }
    
    // MARK: - Recently Played Section
    private func recentlyPlayedSection(game: GameType) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Continue Playing")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.softGray)
            
            Button(action: {
                HapticManager.shared.lightImpact()
                onSelectGame(game)
            }) {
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
                            .frame(width: 56, height: 56)
                        
                        Image(systemName: game.iconName)
                            .font(.system(size: 24))
                            .foregroundColor(.electricCyan)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(game.rawValue)
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundColor(.softGray)
                        
                        let progress = dataManager.getProgress(for: game)
                        Text("Level \(progress.currentLevel(for: progress.highestDifficulty)) • \(progress.highestDifficulty.rawValue)")
                            .font(.system(size: 13, weight: .regular, design: .rounded))
                            .foregroundColor(.softGray.opacity(0.6))
                    }
                    
                    Spacer()
                    
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.electricCyan)
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.lightNavy.opacity(0.8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.electricCyan.opacity(0.3), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
    
    // MARK: - Quick Access Section
    private var quickAccessSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mini-Games")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.softGray)
            
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                ForEach(GameType.allCases, id: \.self) { game in
                    quickAccessCard(for: game)
                }
            }
        }
    }
    
    private func quickAccessCard(for game: GameType) -> some View {
        Button(action: {
            HapticManager.shared.lightImpact()
            onSelectGame(game)
        }) {
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.lightNavy, Color.lightNavy.opacity(0.5)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: game.iconName)
                        .font(.system(size: 22))
                        .foregroundColor(.electricCyan)
                }
                
                Text(game.rawValue)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(.softGray)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.lightNavy.opacity(0.6))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - All Games Button
    private var allGamesButton: some View {
        Button(action: {
            HapticManager.shared.lightImpact()
            onNavigateToGames()
        }) {
            HStack {
                Text("View All Games")
                
                Image(systemName: "arrow.right")
            }
        }
        .buttonStyle(SecondaryButtonStyle())
    }
}


