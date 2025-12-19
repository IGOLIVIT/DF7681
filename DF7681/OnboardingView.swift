//
//  OnboardingView.swift
//  DF7681
//

import SwiftUI
import Foundation

struct OnboardingView: View {
    @ObservedObject var dataManager: GameDataManager
    @State private var currentPage = 0
    @State private var showContent = false
    let onComplete: () -> Void
    
    private let pages: [OnboardingPage] = [
        OnboardingPage(
            title: "Master the Flow",
            subtitle: "Discover the art of controlled motion through engaging physics-based challenges",
            animationType: .gravityPaths
        ),
        OnboardingPage(
            title: "Predict & Adapt",
            subtitle: "Sharpen your intuition by observing patterns and timing your actions perfectly",
            animationType: .balancePoints
        ),
        OnboardingPage(
            title: "Progress Your Way",
            subtitle: "Unlock new levels and difficulties as you develop your spatial thinking skills",
            animationType: .momentum
        ),
        OnboardingPage(
            title: "Ready to Begin",
            subtitle: "Three unique challenges await. Start with any game and discover your strengths",
            animationType: .combined
        )
    ]
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            VStack(spacing: 0) {
                // Page content
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        OnboardingPageView(page: pages[index], isActive: currentPage == index)
                            .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                
                // Bottom section
                VStack(spacing: 24) {
                    // Page indicators
                    HStack(spacing: 10) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            Capsule()
                                .fill(currentPage == index ? Color.electricCyan : Color.softGray.opacity(0.3))
                                .frame(width: currentPage == index ? 24 : 8, height: 8)
                                .animation(.easeInOut(duration: 0.3), value: currentPage)
                        }
                    }
                    .padding(.top, 20)
                    
                    // Continue button
                    Button(action: {
                        HapticManager.shared.lightImpact()
                        if currentPage < pages.count - 1 {
                            withAnimation {
                                currentPage += 1
                            }
                        } else {
                            dataManager.completeOnboarding()
                            onComplete()
                        }
                    }) {
                        Text(currentPage == pages.count - 1 ? "Get Started" : "Continue")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 24)
                    
                    // Skip button (not on last page)
                    if currentPage < pages.count - 1 {
                        Button(action: {
                            HapticManager.shared.selection()
                            dataManager.completeOnboarding()
                            onComplete()
                        }) {
                            Text("Skip")
                                .font(.system(size: 15, weight: .medium, design: .rounded))
                                .foregroundColor(.softGray.opacity(0.6))
                        }
                    } else {
                        Color.clear.frame(height: 20)
                    }
                }
                .padding(.bottom, 40)
            }
            .opacity(showContent ? 1 : 0)
            .offset(y: showContent ? 0 : 20)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                showContent = true
            }
        }
    }
}

struct OnboardingPage {
    let title: String
    let subtitle: String
    let animationType: OnboardingAnimationType
}

enum OnboardingAnimationType {
    case gravityPaths
    case balancePoints
    case momentum
    case combined
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    let isActive: Bool
    
    @State private var animationPhase: CGFloat = 0
    @State private var showElements = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Animation area
            ZStack {
                switch page.animationType {
                case .gravityPaths:
                    GravityPathsAnimation(isActive: isActive, phase: animationPhase)
                case .balancePoints:
                    BalancePointsAnimation(isActive: isActive, phase: animationPhase)
                case .momentum:
                    MomentumAnimation(isActive: isActive, phase: animationPhase)
                case .combined:
                    CombinedAnimation(isActive: isActive, phase: animationPhase)
                }
            }
            .frame(height: 280)
            .opacity(showElements ? 1 : 0)
            .scaleEffect(showElements ? 1 : 0.9)
            
            Spacer()
            
            // Text content
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.softGray)
                    .multilineTextAlignment(.center)
                
                Text(page.subtitle)
                    .font(.system(size: 16, weight: .regular, design: .rounded))
                    .foregroundColor(.softGray.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 32)
            }
            .opacity(showElements ? 1 : 0)
            .offset(y: showElements ? 0 : 20)
            
            Spacer()
        }
        .onChange(of: isActive) { newValue in
            if newValue {
                showElements = false
                withAnimation(.easeOut(duration: 0.5).delay(0.1)) {
                    showElements = true
                }
                withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) {
                    animationPhase = .pi * 2
                }
            }
        }
        .onAppear {
            if isActive {
                withAnimation(.easeOut(duration: 0.5).delay(0.2)) {
                    showElements = true
                }
                withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) {
                    animationPhase = .pi * 2
                }
            }
        }
    }
}

// MARK: - Onboarding Animations

struct GravityPathsAnimation: View {
    let isActive: Bool
    let phase: CGFloat
    
    var body: some View {
        ZStack {
            // Falling dots with paths
            ForEach(0..<5, id: \.self) { index in
                let offset = CGFloat(index) * .pi / 2.5
                let xPos = CGFloat(index - 2) * 50
                let sinValue1 = CGFloat(Foundation.sin(Double(phase + offset)))
                let sinValue2 = CGFloat(Foundation.sin(Double(phase * 0.5 + offset)))
                
                Circle()
                    .fill(index % 2 == 0 ? Color.electricCyan : Color.softGold)
                    .frame(width: 12, height: 12)
                    .offset(
                        x: xPos + sinValue1 * 20,
                        y: sinValue2 * 100
                    )
                    .blur(radius: 0.5)
                
                // Trail
                ForEach(0..<3, id: \.self) { trailIndex in
                    let trailSin1 = CGFloat(Foundation.sin(Double(phase + offset - CGFloat(trailIndex) * 0.2)))
                    let trailSin2 = CGFloat(Foundation.sin(Double(phase * 0.5 + offset - CGFloat(trailIndex) * 0.3)))
                    
                    Circle()
                        .fill((index % 2 == 0 ? Color.electricCyan : Color.softGold).opacity(0.3 - Double(trailIndex) * 0.1))
                        .frame(width: 8 - CGFloat(trailIndex) * 2, height: 8 - CGFloat(trailIndex) * 2)
                        .offset(
                            x: xPos + trailSin1 * 20,
                            y: trailSin2 * 100 - CGFloat(trailIndex) * 15
                        )
                }
            }
            
            // Obstacle pegs
            ForEach(0..<9, id: \.self) { index in
                let row = index / 3
                let col = index % 3
                let xOffset = CGFloat(col - 1) * 60 + (row % 2 == 1 ? 30 : 0)
                let yOffset = CGFloat(row - 1) * 50
                
                Circle()
                    .fill(Color.softGray.opacity(0.3))
                    .frame(width: 16, height: 16)
                    .offset(x: xOffset, y: yOffset)
            }
        }
    }
}

struct BalancePointsAnimation: View {
    let isActive: Bool
    let phase: CGFloat
    
    private func sinDegrees(_ value: CGFloat) -> Double {
        Foundation.sin(Double(value))
    }
    
    private func cosDegrees(_ value: CGFloat) -> Double {
        Foundation.cos(Double(value))
    }
    
    var body: some View {
        ZStack {
            // Central balance beam
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.softGray.opacity(0.5))
                .frame(width: 200, height: 8)
                .rotationEffect(.degrees(sinDegrees(phase) * 10))
            
            // Balance point
            Circle()
                .fill(Color.electricCyan)
                .frame(width: 16, height: 16)
            
            // Moving elements on the beam
            ForEach(0..<3, id: \.self) { index in
                let baseOffset = CGFloat(index - 1) * 70
                let cosValue = CGFloat(cosDegrees(phase + CGFloat(index)))
                let sinValue = CGFloat(sinDegrees(phase * 2 + CGFloat(index)))
                
                Circle()
                    .fill(index == 1 ? Color.softGold : Color.electricCyan.opacity(0.7))
                    .frame(width: 20, height: 20)
                    .offset(
                        x: baseOffset + cosValue * 10,
                        y: -20 + sinValue * 5
                    )
                    .rotationEffect(.degrees(sinDegrees(phase) * 10))
            }
            
            // Grid lines
            ForEach(0..<5, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.softGray.opacity(0.15))
                    .frame(width: 2, height: 280)
                    .offset(x: CGFloat(index - 2) * 50)
            }
            
            ForEach(0..<5, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.softGray.opacity(0.15))
                    .frame(width: 250, height: 2)
                    .offset(y: CGFloat(index - 2) * 50)
            }
        }
    }
}

struct MomentumAnimation: View {
    let isActive: Bool
    let phase: CGFloat
    
    var body: some View {
        ZStack {
            // Gates
            ForEach(0..<3, id: \.self) { index in
                let yOffset = CGFloat(index - 1) * 80
                
                HStack(spacing: 40) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.softGold.opacity(0.6))
                        .frame(width: 8, height: 50)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.softGold.opacity(0.6))
                        .frame(width: 8, height: 50)
                }
                .offset(x: CGFloat(index - 1) * 30, y: yOffset)
            }
            
            // Moving object through gates
            let sinVal = CGFloat(Foundation.sin(Double(phase)))
            let cosVal = CGFloat(Foundation.cos(Double(phase * 0.7)))
            
            Circle()
                .fill(Color.electricCyan)
                .frame(width: 24, height: 24)
                .shadow(color: Color.electricCyan.opacity(0.5), radius: 8)
                .offset(
                    x: sinVal * 60,
                    y: cosVal * 100
                )
            
            // Direction arrows
            ForEach(0..<4, id: \.self) { index in
                let angle = CGFloat(index) * 90
                let angleRad = Double(angle) * .pi / 180
                let cosAngle = CGFloat(Foundation.cos(angleRad))
                let sinAngle = CGFloat(Foundation.sin(angleRad))
                
                Image(systemName: "arrow.right")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Color.electricCyan.opacity(0.4))
                    .offset(x: cosAngle * 100, y: sinAngle * 100)
                    .rotationEffect(.degrees(Double(angle)))
            }
        }
    }
}

struct CombinedAnimation: View {
    let isActive: Bool
    let phase: CGFloat
    
    var body: some View {
        ZStack {
            // Orbital elements
            ForEach(0..<3, id: \.self) { index in
                let radius: CGFloat = 60 + CGFloat(index) * 30
                let speed: CGFloat = 1.0 - CGFloat(index) * 0.2
                let angleValue = Double(phase * speed + CGFloat(index) * 2)
                let cosVal = CGFloat(Foundation.cos(angleValue))
                let sinVal = CGFloat(Foundation.sin(angleValue))
                
                Circle()
                    .stroke(Color.softGray.opacity(0.2), lineWidth: 1)
                    .frame(width: radius * 2, height: radius * 2)
                
                Circle()
                    .fill(index == 0 ? Color.electricCyan : (index == 1 ? Color.softGold : Color.softGray))
                    .frame(width: 14 - CGFloat(index) * 2, height: 14 - CGFloat(index) * 2)
                    .offset(
                        x: cosVal * radius,
                        y: sinVal * radius
                    )
            }
            
            // Central pulsing element
            let pulseScale = CGFloat(Foundation.sin(Double(phase * 2)))
            
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.electricCyan, Color.electricCyan.opacity(0.3)],
                        center: .center,
                        startRadius: 5,
                        endRadius: 25
                    )
                )
                .frame(width: 50, height: 50)
                .scaleEffect(1.0 + pulseScale * 0.1)
            
            // Game icons
            ForEach(0..<3, id: \.self) { index in
                let angle = CGFloat(index) * 120 - 90
                let angleRad = Double(angle) * .pi / 180
                let cosAngle = CGFloat(Foundation.cos(angleRad))
                let sinAngle = CGFloat(Foundation.sin(angleRad))
                let iconScale = CGFloat(Foundation.sin(Double(phase + CGFloat(index))))
                let icons = ["arrow.down.circle", "square.grid.3x3", "arrow.triangle.branch"]
                
                Image(systemName: icons[index])
                    .font(.system(size: 20))
                    .foregroundColor(.softGray.opacity(0.6))
                    .offset(
                        x: cosAngle * 120,
                        y: sinAngle * 120
                    )
                    .scaleEffect(1.0 + iconScale * 0.1)
            }
        }
    }
}
