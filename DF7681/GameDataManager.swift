//
//  GameDataManager.swift
//  DF7681
//

import SwiftUI
import Combine

// MARK: - Difficulty Enum
enum GameDifficulty: String, Codable, CaseIterable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
    
    var multiplier: Double {
        switch self {
        case .easy: return 1.0
        case .medium: return 1.5
        case .hard: return 2.0
        }
    }
    
    var levelCount: Int {
        switch self {
        case .easy: return 5
        case .medium: return 7
        case .hard: return 10
        }
    }
}

// MARK: - Game Type Enum
enum GameType: String, Codable, CaseIterable {
    case pathDrop = "Path Drop"
    case balanceGrid = "Balance Grid"
    case momentumShift = "Momentum Shift"
    
    var description: String {
        switch self {
        case .pathDrop:
            return "Release objects into obstacle fields. Time your drops to reach target zones."
        case .balanceGrid:
            return "Adjust balance points to guide moving elements through spatial puzzles."
        case .momentumShift:
            return "Control directional impulses to guide objects through gates in order."
        }
    }
    
    var iconName: String {
        switch self {
        case .pathDrop: return "arrow.down.circle.fill"
        case .balanceGrid: return "square.grid.3x3.fill"
        case .momentumShift: return "arrow.triangle.branch"
        }
    }
}

// MARK: - Game Progress Model
struct GameProgress: Codable {
    var levelsCompleted: [GameDifficulty: Int]
    var gamesPlayed: Int
    var gamesWon: Int
    var highestDifficulty: GameDifficulty
    var lastPlayedDate: Date?
    
    init() {
        self.levelsCompleted = [.easy: 0, .medium: 0, .hard: 0]
        self.gamesPlayed = 0
        self.gamesWon = 0
        self.highestDifficulty = .easy
        self.lastPlayedDate = nil
    }
    
    var totalLevelsCompleted: Int {
        levelsCompleted.values.reduce(0, +)
    }
    
    var successRate: Double {
        guard gamesPlayed > 0 else { return 0 }
        return Double(gamesWon) / Double(gamesPlayed) * 100
    }
    
    mutating func completeLevel(difficulty: GameDifficulty) {
        let current = levelsCompleted[difficulty] ?? 0
        levelsCompleted[difficulty] = min(current + 1, difficulty.levelCount)
        
        if difficulty.rawValue > highestDifficulty.rawValue {
            highestDifficulty = difficulty
        }
    }
    
    func currentLevel(for difficulty: GameDifficulty) -> Int {
        return (levelsCompleted[difficulty] ?? 0) + 1
    }
    
    func isLevelUnlocked(_ level: Int, difficulty: GameDifficulty) -> Bool {
        let completed = levelsCompleted[difficulty] ?? 0
        return level <= completed + 1
    }
}

// MARK: - User Statistics Model
struct UserStatistics: Codable {
    var totalGamesPlayed: Int
    var totalLevelsCompleted: Int
    var highestDifficultyUnlocked: GameDifficulty
    var overallSuccessRate: Double
    var gameProgress: [String: GameProgress]
    var hasCompletedOnboarding: Bool
    var lastPlayedGame: GameType?
    
    init() {
        self.totalGamesPlayed = 0
        self.totalLevelsCompleted = 0
        self.highestDifficultyUnlocked = .easy
        self.overallSuccessRate = 0
        self.gameProgress = [:]
        self.hasCompletedOnboarding = false
        self.lastPlayedGame = nil
        
        for game in GameType.allCases {
            gameProgress[game.rawValue] = GameProgress()
        }
    }
    
    mutating func updateOverallStats() {
        var totalPlayed = 0
        var totalWon = 0
        var totalCompleted = 0
        var highest: GameDifficulty = .easy
        
        for (_, progress) in gameProgress {
            totalPlayed += progress.gamesPlayed
            totalWon += progress.gamesWon
            totalCompleted += progress.totalLevelsCompleted
            
            if progress.highestDifficulty.rawValue > highest.rawValue {
                highest = progress.highestDifficulty
            }
        }
        
        self.totalGamesPlayed = totalPlayed
        self.totalLevelsCompleted = totalCompleted
        self.highestDifficultyUnlocked = highest
        self.overallSuccessRate = totalPlayed > 0 ? Double(totalWon) / Double(totalPlayed) * 100 : 0
    }
}

// MARK: - Game Data Manager
class GameDataManager: ObservableObject {
    static let shared = GameDataManager()
    
    @Published var statistics: UserStatistics {
        didSet {
            saveStatistics()
        }
    }
    
    private let statisticsKey = "userStatistics"
    
    private init() {
        if let data = UserDefaults.standard.data(forKey: statisticsKey),
           let stats = try? JSONDecoder().decode(UserStatistics.self, from: data) {
            self.statistics = stats
        } else {
            self.statistics = UserStatistics()
        }
    }
    
    private func saveStatistics() {
        if let data = try? JSONEncoder().encode(statistics) {
            UserDefaults.standard.set(data, forKey: statisticsKey)
        }
    }
    
    // MARK: - Public Methods
    
    func completeOnboarding() {
        statistics.hasCompletedOnboarding = true
    }
    
    func recordGamePlayed(game: GameType, won: Bool) {
        var progress = statistics.gameProgress[game.rawValue] ?? GameProgress()
        progress.gamesPlayed += 1
        if won {
            progress.gamesWon += 1
        }
        progress.lastPlayedDate = Date()
        statistics.gameProgress[game.rawValue] = progress
        statistics.lastPlayedGame = game
        statistics.updateOverallStats()
    }
    
    func completeLevelForGame(_ game: GameType, difficulty: GameDifficulty) {
        var progress = statistics.gameProgress[game.rawValue] ?? GameProgress()
        progress.completeLevel(difficulty: difficulty)
        progress.lastPlayedDate = Date()
        statistics.gameProgress[game.rawValue] = progress
        statistics.lastPlayedGame = game
        statistics.updateOverallStats()
    }
    
    func getProgress(for game: GameType) -> GameProgress {
        return statistics.gameProgress[game.rawValue] ?? GameProgress()
    }
    
    func getCurrentLevel(for game: GameType, difficulty: GameDifficulty) -> Int {
        let progress = getProgress(for: game)
        return progress.currentLevel(for: difficulty)
    }
    
    func isLevelUnlocked(game: GameType, level: Int, difficulty: GameDifficulty) -> Bool {
        let progress = getProgress(for: game)
        return progress.isLevelUnlocked(level, difficulty: difficulty)
    }
    
    func getCompletedLevels(for game: GameType, difficulty: GameDifficulty) -> Int {
        let progress = getProgress(for: game)
        return progress.levelsCompleted[difficulty] ?? 0
    }
    
    func resetProgress() {
        statistics = UserStatistics()
    }
    
    func getOverallProgress() -> Double {
        var totalPossible = 0
        var totalCompleted = 0
        
        for game in GameType.allCases {
            for difficulty in GameDifficulty.allCases {
                totalPossible += difficulty.levelCount
                totalCompleted += getCompletedLevels(for: game, difficulty: difficulty)
            }
        }
        
        return totalPossible > 0 ? Double(totalCompleted) / Double(totalPossible) : 0
    }
}


