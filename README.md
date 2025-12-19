# Software - Cute Chat Ollama

## Description
Cute ChatOllama is a lightweight macOS chat demo built with Swift and SwiftUI that uses an Ollama model to generate responses in a "kawaii" (cute) style. The app presents a pink/purple themed UI and sends user messages to an Ollama server via HTTP POST requests.

This repository contains the minimal client UI and the networking glue to demonstrate integrating Ollama locally or on a self-hosted server.

In bullet summary:
- Sweet, kawaii-themed chat UI built with SwiftUI
- Sends messages to an Ollama model using POST
- Simple, easy-to-run demo for local experimentation

## Prerequisites
1. Xcode
2. An Ollama server running locally or accessible from this machine. See https://ollama.com for setup details.

## Quick start
1. Start your Ollama server (example: `ollama serve` if installed locally).
2. Open the Xcode project: `ChatOllama.xcodeproj`.
3. Select the `ChatOllama` target and a macOS run destination, then click Run (⌘R).
4. Type a message in the app and send — the app will POST the message to your Ollama server and display the kawaii-styled reply.

Example:
![chat_screen.png](chat_screen.png)


If your Ollama server is not running on the default host/port, update the app's networking configuration before running.

## Keywords
![swift](https://img.shields.io/badge/Language-swift-red)
![ollama](https://img.shields.io/badge/Ollama-white)