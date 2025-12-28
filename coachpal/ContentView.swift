// ============================================
// iOS App - ContentView.swift
// ============================================
import SwiftUI
import AVFoundation
import WatchConnectivity
import Combine

struct Exercise: Identifiable, Codable {
    var id = UUID()
    var name: String
    var duration: Int
}

struct ContentView: View {
    @StateObject private var viewModel = WorkoutViewModel()
    @State private var showingAddExercise = false
    
    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(gradient: Gradient(colors: [Color.blue.opacity(0.1), Color.indigo.opacity(0.2)]), startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()
                
                VStack(spacing: 20) {
                    // Watch Status
                    if viewModel.isWatchConnected {
                        HStack {
                            Image(systemName: "applewatch")
                            Text("Watch Connected")
                                .font(.caption)
                        }
                        .foregroundColor(.green)
                        .padding(8)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    // Timer Display
                    TimerDisplayView(viewModel: viewModel)
                        .padding()
                    
                    // Send to Watch Button
                    Button(action: { viewModel.sendWorkoutToWatch() }) {
                        Label("Send to Apple Watch", systemImage: "applewatch.radiowaves.left.and.right")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(viewModel.isWatchConnected ? Color.blue : Color.gray)
                            .cornerRadius(15)
                    }
                    .disabled(!viewModel.isWatchConnected)
                    .padding(.horizontal)
                    
                    // Exercise List
                    ExerciseListView(viewModel: viewModel)
                        .padding(.horizontal)
                }
            }
            .navigationTitle("Workout Timer")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddExercise = true }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showingAddExercise) {
                AddExerciseView(viewModel: viewModel)
            }
        }
    }
}

struct TimerDisplayView: View {
    @ObservedObject var viewModel: WorkoutViewModel
    
    var body: some View {
        VStack(spacing: 16) {
            if viewModel.isComplete {
                VStack {
                    Text("Workout Complete! 🎉")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    
                    Button(action: { viewModel.resetWorkout() }) {
                        Text("Start New Workout")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.indigo)
                            .cornerRadius(15)
                    }
                    .padding(.top)
                }
            } else if !viewModel.exercises.isEmpty {
                VStack(spacing: 12) {
                    Text(viewModel.currentExercise?.name ?? "")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.gray)
                    
                    Text(viewModel.formattedTime)
                        .font(.system(size: 72, weight: .bold, design: .rounded))
                        .foregroundColor(.indigo)
                    
                    Text("Exercise \(viewModel.currentExerciseIndex + 1) of \(viewModel.exercises.count)")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                    
                    // Progress Bar
                    ProgressView(value: viewModel.progress)
                        .progressViewStyle(LinearProgressViewStyle(tint: .indigo))
                        .scaleEffect(x: 1, y: 2, anchor: .center)
                        .padding(.vertical)
                    
                    // Controls
                    HStack(spacing: 20) {
                        Button(action: { viewModel.toggleTimer() }) {
                            Image(systemName: viewModel.isRunning ? "pause.circle.fill" : "play.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.indigo)
                        }
                        
                        Button(action: { viewModel.resetWorkout() }) {
                            Image(systemName: "arrow.counterclockwise.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.gray)
                        }
                    }
                }
            } else {
                Text("Add exercises to get started")
                    .font(.title3)
                    .foregroundColor(.gray)
                    .padding()
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(25)
        .shadow(radius: 10)
    }
}

struct ExerciseListView: View {
    @ObservedObject var viewModel: WorkoutViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Workout Sequence")
                .font(.headline)
                .padding(.horizontal)
            
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(Array(viewModel.exercises.enumerated()), id: \.element.id) { index, exercise in
                        ExerciseRow(
                            exercise: exercise,
                            isActive: index == viewModel.currentExerciseIndex && !viewModel.isComplete,
                            onDelete: { viewModel.deleteExercise(exercise) }
                        )
                    }
                }
            }
        }
    }
}

struct ExerciseRow: View {
    let exercise: Exercise
    let isActive: Bool
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.name)
                    .font(.headline)
                Text("\(exercise.duration)s")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
        }
        .padding()
        .background(isActive ? Color.indigo.opacity(0.2) : Color.white)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isActive ? Color.indigo : Color.clear, lineWidth: 2)
        )
    }
}

struct AddExerciseView: View {
    @ObservedObject var viewModel: WorkoutViewModel
    @Environment(\.dismiss) var dismiss
    @State private var exerciseName = ""
    @State private var duration = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Exercise Details")) {
                    TextField("Exercise Name", text: $exerciseName)
                    TextField("Duration (seconds)", text: $duration)
                        .keyboardType(.numberPad)
                }
            }
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        if let durationInt = Int(duration), !exerciseName.isEmpty {
                            viewModel.addExercise(name: exerciseName, duration: durationInt)
                            dismiss()
                        }
                    }
                    .disabled(exerciseName.isEmpty || Int(duration) == nil)
                }
            }
        }
    }
}

class WorkoutViewModel: NSObject, ObservableObject, WCSessionDelegate {
    @Published var exercises: [Exercise] = [
        Exercise(name: "Push-ups", duration: 30),
        Exercise(name: "Rest", duration: 10),
        Exercise(name: "Squats", duration: 45),
        Exercise(name: "Rest", duration: 15),
        Exercise(name: "Plank", duration: 60)
    ]
    
    @Published var currentExerciseIndex = 0
    @Published var timeRemaining = 30
    @Published var isRunning = false
    @Published var isComplete = false
    @Published var isWatchConnected = false
    
    private var timer: Timer?
    private var session: WCSession?
    
    var currentExercise: Exercise? {
        guard currentExerciseIndex < exercises.count else { return nil }
        return exercises[currentExerciseIndex]
    }
    
    var formattedTime: String {
        let minutes = timeRemaining / 60
        let seconds = timeRemaining % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    var progress: Double {
        let totalTime = exercises.reduce(0) { $0 + $1.duration }
        let completedTime = exercises.prefix(currentExerciseIndex).reduce(0) { $0 + $1.duration }
        let currentProgress = (currentExercise?.duration ?? 0) - timeRemaining
        return Double(completedTime + currentProgress) / Double(totalTime)
    }
    
    override init() {
        super.init()
        timeRemaining = exercises.first?.duration ?? 0
        setupWatchConnectivity()
    }
    
    private func setupWatchConnectivity() {
        if WCSession.isSupported() {
            session = WCSession.default
            session?.delegate = self
            session?.activate()
        }
    }
    
    func sendWorkoutToWatch() {
        guard let session = session, session.isReachable else {
            print("Watch not reachable")
            return
        }
        
        let exercisesData = exercises.map { ["name": $0.name, "duration": $0.duration] }
        let message: [String: Any] = [
            "action": "sendWorkout",
            "exercises": exercisesData
        ]
        
        session.sendMessage(message, replyHandler: nil) { error in
            print("Error sending workout: \(error.localizedDescription)")
        }
    }
    
    func toggleTimer() {
        isRunning.toggle()
        
        if isRunning {
            startTimer()
            sendTimerState()
        } else {
            stopTimer()
            sendTimerState()
        }
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func tick() {
        if timeRemaining > 0 {
            timeRemaining -= 1
            sendTimerState()
            
            if timeRemaining <= 3 && timeRemaining > 0 {
                playBeep()
                sendBeepCommand()
            }
            
            if timeRemaining == 0 {
                playBeep()
                sendBeepCommand()
                moveToNextExercise()
            }
        }
    }
    
    private func moveToNextExercise() {
        if currentExerciseIndex < exercises.count - 1 {
            currentExerciseIndex += 1
            timeRemaining = exercises[currentExerciseIndex].duration
            sendTimerState()
        } else {
            isRunning = false
            isComplete = true
            stopTimer()
            sendTimerState()
        }
    }
    
    func resetWorkout() {
        stopTimer()
        isRunning = false
        currentExerciseIndex = 0
        timeRemaining = exercises.first?.duration ?? 0
        isComplete = false
        sendTimerState()
    }
    
    func addExercise(name: String, duration: Int) {
        let newExercise = Exercise(name: name, duration: duration)
        exercises.append(newExercise)
        
        if exercises.count == 1 {
            timeRemaining = duration
        }
    }
    
    func deleteExercise(_ exercise: Exercise) {
        exercises.removeAll { $0.id == exercise.id }
        
        if currentExerciseIndex >= exercises.count {
            currentExerciseIndex = max(0, exercises.count - 1)
        }
        
        if let current = currentExercise {
            timeRemaining = current.duration
        }
    }
    
    private func sendTimerState() {
        guard let session = session, session.isReachable else { return }
        
        let message: [String: Any] = [
            "action": "updateTimer",
            "currentIndex": currentExerciseIndex,
            "timeRemaining": timeRemaining,
            "isRunning": isRunning,
            "isComplete": isComplete
        ]
        
        session.sendMessage(message, replyHandler: nil)
    }
    
    private func sendBeepCommand() {
        guard let session = session, session.isReachable else { return }
        
        let message: [String: Any] = ["action": "playBeep"]
        session.sendMessage(message, replyHandler: nil)
    }
    
    private func playBeep() {
        AudioServicesPlaySystemSound(1057)
    }
    
    // MARK: - WCSessionDelegate Methods

    // MARK: - WCSessionDelegate Methods
    
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async {
            self.isWatchConnected = session.isReachable
        }
    }
    
    func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async {
            self.isWatchConnected = session.isReachable
        }
    }
    
    
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) {}
}

#Preview {
    ContentView()
}

