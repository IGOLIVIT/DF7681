//
//  ContentView.swift
//  DF7681
//

import SwiftUI

// MARK: - Navigation State
enum AppScreen: Equatable {
    case onboarding
    case home
    case gamesHub
    case gameDetail(GameType)
    case playingGame(GameType, Int, GameDifficulty)
    case settings
    
    static func == (lhs: AppScreen, rhs: AppScreen) -> Bool {
        switch (lhs, rhs) {
        case (.onboarding, .onboarding),
             (.home, .home),
             (.gamesHub, .gamesHub),
             (.settings, .settings):
            return true
        case let (.gameDetail(l), .gameDetail(r)):
            return l == r
        case let (.playingGame(lt, ll, ld), .playingGame(rt, rl, rd)):
            return lt == rt && ll == rl && ld == rd
        default:
            return false
        }
    }
}

// MARK: - Main Content View
struct ContentView: View {
    @StateObject private var dataManager = GameDataManager.shared
    @State private var currentScreen: AppScreen = .onboarding
    @State private var navigationStack: [AppScreen] = []
    
    var body: some View {
        ZStack {
            Color.deepNavy.ignoresSafeArea()
            
            screenContent
                .transition(.opacity.combined(with: .move(edge: .trailing)))
        }
        .onAppear {
            // Check if onboarding is completed
            if dataManager.statistics.hasCompletedOnboarding {
                currentScreen = .home
            }
        }
    }
    
    @ViewBuilder
    private var screenContent: some View {
        switch currentScreen {
        case .onboarding:
            OnboardingView(dataManager: dataManager) {
                withAnimation(.easeInOut(duration: 0.3)) {
                    navigateTo(.home)
                }
            }
            
        case .home:
            HomeView(
                dataManager: dataManager,
                onNavigateToGames: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateTo(.gamesHub)
                    }
                },
                onNavigateToSettings: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateTo(.settings)
                    }
                },
                onSelectGame: { game in
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateTo(.gameDetail(game))
                    }
                }
            )
            
        case .gamesHub:
            MiniGamesHubView(
                dataManager: dataManager,
                onBack: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateBack()
                    }
                },
                onSelectGame: { game in
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateTo(.gameDetail(game))
                    }
                }
            )
            
        case .gameDetail(let game):
            GameDetailView(
                dataManager: dataManager,
                game: game,
                onBack: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateBack()
                    }
                },
                onStartLevel: { level, difficulty in
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateTo(.playingGame(game, level, difficulty))
                    }
                }
            )
            
        case .playingGame(let game, let level, let difficulty):
            gameView(game: game, level: level, difficulty: difficulty)
            
        case .settings:
            SettingsView(
                dataManager: dataManager,
                onBack: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateBack()
                    }
                }
            )
        }
    }
    
    @ViewBuilder
    private func gameView(game: GameType, level: Int, difficulty: GameDifficulty) -> some View {
        switch game {
        case .pathDrop:
            PathDropGameView(
                dataManager: dataManager,
                level: level,
                difficulty: difficulty,
                onComplete: { won in
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateBack()
                    }
                },
                onBack: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateBack()
                    }
                }
            )
            
        case .balanceGrid:
            BalanceGridGameView(
                dataManager: dataManager,
                level: level,
                difficulty: difficulty,
                onComplete: { won in
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateBack()
                    }
                },
                onBack: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateBack()
                    }
                }
            )
            
        case .momentumShift:
            MomentumShiftGameView(
                dataManager: dataManager,
                level: level,
                difficulty: difficulty,
                onComplete: { won in
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateBack()
                    }
                },
                onBack: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        navigateBack()
                    }
                }
            )
        }
    }
    
    // MARK: - Navigation Helpers
    
    private func navigateTo(_ screen: AppScreen) {
        navigationStack.append(currentScreen)
        currentScreen = screen
    }
    
    private func navigateBack() {
        if let previousScreen = navigationStack.popLast() {
            currentScreen = previousScreen
        }
    }
}

#Preview {
    ContentView()
}
