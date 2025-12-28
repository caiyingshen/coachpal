import SwiftUI
import WatchConnectivity
import Combine

struct ContentView: View {
    @StateObject private var viewModel = WatchWorkoutViewModel()
    
    var body: some View {
        VStack(spacing: 12) {
            if viewModel.exercises.isEmpty {
                Text("Send workout from iPhone")
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.gray)
            } else if viewModel.isComplete {
                VStack {
                    Text("Complete!")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    
                    Button(action: { viewModel.reset() }) {
                        Image(systemName: "arrow.counterclockwise")
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else {
                VStack(spacing: 8) {
                    Text(viewModel.currentExerciseName)
                        .font(.headline)
                        .lineLimit(2)
                        .minimumScaleFactor(0.5)
                    
                    Text(viewModel.formattedTime)
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundColor(.blue)
                    
                    Text("\(viewModel.currentIndex + 1)/\(viewModel.exercises.count)")
                        .font(.caption2)
                        .foregroundColor(.gray)
                    
                    ProgressView(value: viewModel.progress)
                        .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                    
                    HStack(spacing: 16) {
                        Button(action: { viewModel.toggleTimer() }) {
                            Image(systemName: viewModel.isRunning ? "pause.fill" : "play.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        
                        Button(action: { viewModel.reset() }) {
                            Image(systemName: "arrow.counterclockwise")
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
        }
        .padding()
    }
}

struct Exercise: Identifiable, Codable {
    var id = UUID()
    var name: String
    var duration: Int
}

class WatchWorkoutViewModel: NSObject, ObservableObject, WCSessionDelegate {
    @Published var exercises: [Exercise] = []
    @Published var currentIndex = 0
    @Published var timeRemaining = 0
    @Published var isRunning = false
    @Published var isComplete = false
    
    private var session: WCSession?
    
    var currentExerciseName: String {
        guard currentIndex < exercises.count else { return "" }
        return exercises[currentIndex].name
    }
    
    var formattedTime: String {
        let minutes = timeRemaining / 60
        let seconds = timeRemaining % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    var progress: Double {
        let totalTime = exercises.reduce(0) { $0 + $1.duration }
        guard totalTime > 0 else { return 0 }
        
        let completedTime = exercises.prefix(currentIndex).reduce(0) { $0 + $1.duration }
        let currentProgress = (exercises[safe: currentIndex]?.duration ?? 0) - timeRemaining
        return Double(completedTime + currentProgress) / Double(totalTime)
    }
    
    override init() {
        super.init()
        setupWatchConnectivity()
    }
    
    private func setupWatchConnectivity() {
        if WCSession.isSupported() {
            session = WCSession.default
            session?.delegate = self
            session?.activate()
        }
    }
    
    func toggleTimer() {
        sendAction("toggle")
    }
    
    func reset() {
        sendAction("reset")
    }
    
    private func sendAction(_ action: String) {
        guard let session = session, session.isReachable else { return }
        
        let message: [String: Any] = ["action": action]
        session.sendMessage(message, replyHandler: nil)
    }
    
    private func playBeep() {
        WKInterfaceDevice.current().play(.notification)
    }
    
    // MARK: - WCSessionDelegate Methods
    
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        print("Watch session activated")
    }
    
    func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        DispatchQueue.main.async {
            guard let action = message["action"] as? String else { return }
            
            switch action {
            case "sendWorkout":
                if let exercisesData = message["exercises"] as? [[String: Any]] {
                    self.exercises = exercisesData.compactMap { dict in
                        guard let name = dict["name"] as? String,
                              let duration = dict["duration"] as? Int else { return nil }
                        return Exercise(name: name, duration: duration)
                    }
                    if !self.exercises.isEmpty {
                        self.currentIndex = 0
                        self.timeRemaining = self.exercises[0].duration
                        self.isComplete = false
                    }
                }
                
            case "updateTimer":
                if let index = message["currentIndex"] as? Int {
                    self.currentIndex = index
                }
                if let time = message["timeRemaining"] as? Int {
                    self.timeRemaining = time
                }
                if let running = message["isRunning"] as? Bool {
                    self.isRunning = running
                }
                if let complete = message["isComplete"] as? Bool {
                    self.isComplete = complete
                }
                
            case "playBeep":
                self.playBeep()
                
            default:
                break
            }
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

#Preview {
    ContentView()
}
