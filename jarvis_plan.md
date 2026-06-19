# Pepe Assistant - Flutter Mobile Application Plan

This plan outlines the design and implementation of a Flutter mobile application named **Pepe**, which acts as a voice assistant responding to the phrase **"Hey, Pepe"** (or just "Pepe") and other custom voice commands.

---

## 📱 Tech Stack & Packages
To implement speech recognition, wake-word-like detection, and voice responses in Flutter, we will use the following packages:
1. **`speech_to_text`**: For converting spoken audio input to text in real-time.
2. **`flutter_tts`**: For text-to-speech voice feedback from Pepe.
3. **`avatar_glow`** (Optional but recommended): For a beautiful, pulsing microphone animation when Pepe is listening.
4. **`permission_handler`**: To request microphone and audio recording permissions gracefully.

---

## 🎨 UI Design Concept
- **Theme**: Sleek, modern dark mode with neon green accents (fitting the "Pepe" theme).
- **Core Elements**:
  - A large, animated glowing central button/avatar (representing Pepe).
  - Status indicator text (e.g., *"Say 'Hey Pepe'..."*, *"Listening..."*, *"Thinking..."*, *"Speaking..."*).
  - A chat/transcript log showing your spoken words and Pepe's responses.

---

## 🔄 App Architecture & Logic Flow

```mermaid
graph TD
    A[Launch Pepe App] --> B[Request Mic Permissions]
    B -->|Granted| C[Initialize Speech & TTS engines]
    C --> D[Continuous Listening Mode]
    D -->|Audio Input| E[Speech-to-Text Conversion]
    E --> F{Contains 'Hey Pepe'?}
    F -->|No| D
    F -->|Yes| G[Trigger Activated State]
    G --> H[Listen for Command / Phrase]
    H --> I{Match Command}
    I -->|Greeting| J[Speak Greeting]
    I -->|Time| K[Speak Current Time]
    I -->|Unknown| L[Speak 'Ribbit, I did not catch that']
    J --> D
    K --> D
    L --> D
```

---

## 🛠️ Step-by-Step Implementation

### Step 1: Initialize the Flutter Project
- Run `flutter create pepe` in the [Desktop/AntiPro](file:///C:/Users/Chileshe/Desktop/AntiPro) directory.
- Update `pubspec.yaml` with required dependencies (`speech_to_text`, `flutter_tts`, `permission_handler`).

### Step 2: Platform Configuration (Crucial for Permission Approval)
- **Android**: Add mic permissions and service query declarations in `AndroidManifest.xml`.
- **iOS**: Add `NSSpeechRecognitionUsageDescription` and `NSMicrophoneUsageDescription` to `Info.plist`.

### Step 3: Implement Assistant Service Manager (`pepe_service.dart`)
- Create a clean wrapper class to manage:
  - Speech initialization.
  - Active listening.
  - Parsing the spoken words for the wake phrase **"hey, pepe"**.
  - Speaking back using Flutter TTS.

### Step 4: Build the Responsive UI (`main.dart`)
- Create a dark theme layout.
- Build the glowing central visualizer that reacts to the active listening state.
- Display a log of the dialog transcripts.

### Step 5: Test and Refine
- Ensure permissions are handled gracefully.
- Test speech-to-text accuracy and tweak the keyword detection threshold for "Hey, Pepe".
