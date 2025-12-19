/**
 ChatOllama features:
 - Colourful UI
 - Models selection on top
 - Answer in sweet tone

 - Authors: Kueh Zi Ming
 - Last Modified: August 19, 2025
 */

import SwiftUI
import Combine
import AppKit // For access to NSColor

// MARK: - Centralized Color Palette
struct ColorPalette {
    static let candyYellow = Color(red: 0.99, green: 0.96, blue: 0.76)
    static let candyOrange = Color(red: 1.0, green: 0.7, blue: 0.5)
    static let candyPink = Color(red: 1.0, green: 0.65, blue: 0.8)
    static let candyPurple = Color(red: 0.8, green: 0.6, blue: 0.95)
}

// MARK: - 1. Ollama Service and Models

// A simple Message model
struct Message: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

// The request body to send to Ollama
struct OllamaGenerateRequest: Encodable {
    let model: String
    let prompt: String
    let stream: Bool
}

// The top-level response from the Ollama API
struct OllamaGenerateResponse: Decodable {
    let response: String?
    let done: Bool
}

// The response for listing models from /api/tags
struct OllamaModelResponse: Decodable {
    let models: [ModelTag]
}

struct ModelTag: Decodable, Identifiable {
    let name: String
    let id = UUID()
}

// MARK: - 2. ViewModel for Chat Logic

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var currentAIMessage: String = ""
    @Published var isTyping: Bool = false
    @Published var availableModels: [String] = []
    @Published var selectedModel: String = ""

    init() {
        Task {
            await fetchAvailableModels()
        }
    }

    func sendMessage(_ userInput: String) {
        let userMessage = Message(text: userInput, isUser: true)
        messages.append(userMessage)

        isTyping = true
        
        Task {
            await fetchFromOllama(prompt: userInput)
        }
    }

    private func fetchAvailableModels() async {
        guard let url = URL(string: "http://localhost:11434/api/tags") else { return }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(OllamaModelResponse.self, from: data)
            let modelNames = response.models.map { $0.name }
            
            self.availableModels = modelNames
            if let firstModel = modelNames.first {
                self.selectedModel = firstModel
            }
        } catch {
            print("Error fetching models:", error)
        }
    }

    private func fetchFromOllama(prompt: String) async {
        guard !selectedModel.isEmpty else {
            print("No model selected.")
            isTyping = false
            return
        }
        guard let url = URL(string: "http://localhost:11434/api/generate") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var new_prompt = "The theme is Candyland, so responds in a sweet tone: " + prompt;
        let requestBody = OllamaGenerateRequest(model: selectedModel, prompt: new_prompt, stream: true)
        request.httpBody = try? JSONEncoder().encode(requestBody)

        do {
            let (stream, _) = try await URLSession.shared.bytes(for: request)

            for try await line in stream.lines {
                guard let data = line.data(using: .utf8) else { continue }
                guard let response = try? JSONDecoder().decode(OllamaGenerateResponse.self, from: data) else { continue }

                if let chunk = response.response {
                    // Simulate typing without breaking words
                    for character in chunk {
                        await MainActor.run {
                            self.currentAIMessage += String(character)
                            //self.currentAIMessage = aiText
                        }
                        try? await Task.sleep(nanoseconds: 1000000)
                    }
                }

                if response.done {
                    self.messages.append(Message(text: self.currentAIMessage, isUser: false))
                    self.currentAIMessage = ""
                    self.isTyping = false
                    break
                }
            }

        } catch {
            print("Error streaming:", error)
            isTyping = false
        }
    }
}

// MARK: - 3. SwiftUI Views

struct ContentView: View {
    @StateObject private var vm = ChatViewModel()
    @State private var inputText: String = ""
    @FocusState private var isInputActive: Bool

    @Environment(\.colorScheme) var colorScheme

    private var sendButtonGradient: LinearGradient {
        LinearGradient(
            colors: [
                        Color(red: 0.2, green: 0.6, blue: 1.0), // sky blue
                        Color(red: 0.0, green: 0.3, blue: 0.8)  // deep blue
                    ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    // Simple polka dot pattern
    private var polkaDotBackground: some View {
        ColorPalette.candyPink.overlay(
            VStack(spacing: 40) {
                ForEach(0..<10) { row in
                    HStack(spacing: 40) {
                        ForEach(0..<10) { col in
                            Circle()
                                .fill(col % 2 == 0 ? ColorPalette.candyPurple.opacity(0.3) : ColorPalette.candyYellow.opacity(0.3))
                                .frame(width: 10, height: 10)
                        }
                    }
                }
            }
        )
        .ignoresSafeArea()
    }

    var body: some View {
        ZStack {
            polkaDotBackground
            
            // NOTE: Add your cupcake image here as a separate layer
            // For example:
            // Image("cupcake_image_name")
            //     .resizable()
            //     .scaledToFit()
            //     .frame(width: 100, height: 100)
            //     .offset(x: 200, y: 150)
            
            VStack(spacing: 0) {
                modelPicker
                
                chatHistoryView
                
                inputView
            }
        }
        .frame(minWidth: 650, minHeight: 480)
    }
    
    private var modelPicker: some View {
        HStack {
            Menu {
                if vm.availableModels.isEmpty {
                    Text("No models found")
                } else {
                    ForEach(vm.availableModels, id: \.self) { model in
                        Button(action: { vm.selectedModel = model }) {
                            HStack {
                                Text(model)
                                if vm.selectedModel == model {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Text(vm.selectedModel.isEmpty ? "Loading Models..." : vm.selectedModel)
                    Image(systemName: "chevron.down.square.fill")
                }
                .font(.subheadline)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.ultraThinMaterial)
                        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 5)
                )
                .foregroundColor(.primary)
                .disabled(vm.isTyping || vm.availableModels.isEmpty)
            }
            .menuStyle(.borderlessButton)
            .padding(.horizontal)
            .padding(.vertical, 8)
            
            Spacer()
        }
        .background(.clear)
        .border(width: 1, edges: [.bottom], color: Color(nsColor: .separatorColor))
    }

    private var chatHistoryView: some View {
        ScrollView {
            VStack(spacing: 12) {
                if vm.messages.isEmpty && !vm.isTyping {
                    WelcomeView()
                        .transition(.opacity)
                } else {
                    ForEach(vm.messages) { message in
                        BubbleView(text: message.text, isUser: message.isUser)
                    }
                    if !vm.currentAIMessage.isEmpty {
                        BubbleView(text: vm.currentAIMessage, isUser: false)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
        }
    }

    private var inputView: some View {
        HStack(spacing: 12) {
            TextField("Type your message...", text: $inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .focused($isInputActive)
                .font(.body)
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(LinearGradient(
                            colors: [
                                        Color(red: 0.2, green: 0.6, blue: 1.0), // sky blue
                                        Color(red: 0.0, green: 0.3, blue: 0.8)  // deep blue
                                    ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 5)
                        .opacity(0.3)
                )
                .lineLimit(5)
                .disabled(vm.isTyping || vm.availableModels.isEmpty)

            Button(action: {
                let message = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
                if !message.isEmpty {
                    vm.sendMessage(message)
                    inputText = ""
                }
            }) {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(sendButtonGradient)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(inputText.isEmpty || vm.isTyping || vm.availableModels.isEmpty)
        }
        .padding()
        .background(.clear)
    }
}

// MARK: - Reusable Views

struct BubbleView: View {
    let text: String
    let isUser: Bool

    @Environment(\.colorScheme) var colorScheme

    var userBubbleGradient: LinearGradient {
        LinearGradient(
            colors: [ColorPalette.candyOrange, ColorPalette.candyPink],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var aiBubbleGradient: LinearGradient {
        LinearGradient(
            colors: [ColorPalette.candyYellow, ColorPalette.candyPurple],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        HStack {
            if isUser { Spacer() }

            Text(text)
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(isUser ? userBubbleGradient : aiBubbleGradient)
                        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 5)
                )
                .foregroundColor(isUser ? .white : .primary)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .frame(maxWidth: 420, alignment: isUser ? .trailing : .leading)
                .padding(.horizontal)

            if !isUser { Spacer() }
        }
        .padding(.vertical, 4)
    }
}

struct WelcomeView: View {
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "sparkles.square.filled.on.square")
                .font(.system(size: 60))
                .foregroundColor(colorScheme == .dark ? ColorPalette.candyPink : ColorPalette.candyYellow)
            Text("Welcome to the Sweet-Talk AI!")
                .font(.title2.bold())
                .foregroundColor(.primary)
            Text("Let's get chatting about all your sweetest wonders.")
                .foregroundColor(.secondary)
        }
        .multilineTextAlignment(.center)
        .padding(50)
        .frame(maxHeight: .infinity)
    }
}

extension View {
    func border<S: ShapeStyle>(width: CGFloat = 1, edges: Edge.Set, color: S) -> some View {
        overlay(
            Group {
                if edges.contains(.top) {
                    VStack {
                        Rectangle().fill(color).frame(height: width)
                        Spacer()
                    }
                }
                if edges.contains(.bottom) {
                    VStack {
                        Spacer()
                        Rectangle().fill(color).frame(height: width)
                    }
                }
                if edges.contains(.leading) {
                    HStack {
                        Rectangle().fill(color).frame(width: width)
                        Spacer()
                    }
                }
                if edges.contains(.trailing) {
                    HStack {
                        Spacer()
                        Rectangle().fill(color).frame(width: width)
                    }
                }
            }
        )
    }
}
