# ClawTalk iOS

AI Voice & Chat Communication App for iOS

## Overview

ClawTalk is a purpose-built mobile communication app designed specifically for human-to-AI agent interaction. The core experience: Tap your headphone → Speak → AI replies directly in your ear.

## Features

- **Voice-First Interface**: Primary interaction through voice with headphone button support
- **Real-time Chat**: Text-based chat as a fallback interface
- **AI Agent Management**: Connect and communicate with multiple AI agents
- **WebSocket Communication**: Persistent bidirectional connection with OpenClaw Gateway
- **Siri Integration**: "Hey Siri, talk to agent" support via App Intents
- **Background Audio**: Continues voice sessions when app is in background
- **Live Activities**: Dynamic Island support for voice status (iOS 16.1+)

## Requirements

- iOS 17.0+
- Xcode 15.0+
- Swift 5.9+
- OpenClaw Gateway instance

## Project Structure

```
ClawTalk/
├── App/                        # App entry point and configuration
│   ├── ClawTalkApp.swift
│   ├── AppDelegate.swift
│   └── Configuration.swift
├── Core/                       # Core functionality
│   ├── Network/               # WebSocket client and protocol
│   ├── Storage/               # SwiftData models and persistence
│   └── Extensions/            # Utility extensions
├── Voice/                      # Voice engine
│   ├── VoiceEngine.swift
│   ├── AudioCapture.swift
│   ├── AudioStreamPlayer.swift
│   ├── VADDetector.swift
│   ├── HeadphoneHandler.swift
│   ├── AudioSessionManager.swift
│   └── SiriIntents/           # Siri Shortcuts integration
├── Features/                   # UI features
│   ├── Chat/                  # Chat interface
│   ├── Voice/                 # Voice overlay
│   ├── Agents/                # Agent management
│   └── Settings/              # Settings screen
├── Services/                   # Background services
│   ├── NotificationService.swift
│   └── LiveActivityManager.swift
└── Resources/                  # Assets and configuration
```

## Setup

1. Clone the repository:
```bash
git clone https://github.com/hokgt/iOSClawClient.git
cd iOSClawClient
```

2. Copy and configure the config file:
```bash
cp ClawTalk/Resources/config.example.json ClawTalk/Resources/config.json
```

3. Edit `config.json` with your settings:
   - Gateway URL and API key
   - STT/TTS API keys (Deepgram, ElevenLabs)
   - Voice settings

4. Open in Xcode:
```bash
open ClawTalk.xcodeproj
```

5. Set your development team in Signing & Capabilities

6. Build and run (⌘R)

## Configuration

### Gateway Settings

Configure the OpenClaw Gateway connection in `config.json`:

```json
{
  "gateway": {
    "url": "wss://your-gateway.com/ws",
    "api_key": "your_api_key"
  }
}
```

### Voice Settings

Adjust voice detection and TTS settings:

```json
{
  "voice": {
    "stt_provider": "deepgram",
    "stt_api_key": "...",
    "tts_provider": "elevenlabs",
    "tts_api_key": "...",
    "vad_sensitivity": 0.5,
    "silence_timeout_ms": 1500
  }
}
```

## Siri Integration

### Setup Siri Shortcuts

1. After installing the app, go to iOS Settings → Shortcuts
2. Add "Talk to Agent" shortcut
3. Optionally configure AirPods button:
   - Settings → Bluetooth → AirPods → Press & Hold
   - Select "Siri Shortcut" → "Talk to Agent"

### Usage

- "Hey Siri, talk to agent"
- "Hey Siri, send message to agent"
- Long-press AirPods (if configured)

## Architecture

### WebSocket Protocol

Client and server communicate via JSON messages over WebSocket:

**Client → Server:**
- `authenticate` - Authenticate with API key
- `send_message` - Send text message
- `start_voice` - Start voice session
- `audio_chunk` - Stream audio data
- `stop_voice` - End voice session

**Server → Client:**
- `authenticated` - Authentication success
- `message` - New message from agent
- `transcript` - Voice transcription
- `audio_chunk` - TTS audio data
- `voice_started` / `voice_stopped` - Voice session events

### Voice Pipeline

1. User taps headphone button
2. App captures audio (16kHz PCM16 mono)
3. Audio streamed to gateway via WebSocket
4. Gateway → Deepgram (STT) → OpenClaw agent
5. Agent response → ElevenLabs (TTS)
6. Audio streamed back to app
7. App plays audio through headphones

Target latency: < 2 seconds end-to-end

## Permissions

The app requires:

- **Microphone**: For voice input
- **Speech Recognition**: For local VAD
- **Background Audio**: For continued voice sessions
- **Notifications**: For incoming messages

All permissions are requested on first use with clear explanations.

## Development

### Dependencies

This project uses native iOS frameworks only:
- SwiftUI for UI
- AVFoundation for audio
- Combine for reactive programming
- SwiftData for persistence
- AppIntents for Siri integration

### Build Variants

- **Debug**: Development build with logging
- **Release**: Production build, optimized

### Testing

Run tests:
```bash
xcodebuild test -project ClawTalk.xcodeproj -scheme ClawTalk -destination 'platform=iOS Simulator,name=iPhone 15'
```

## Deployment

### TestFlight

1. Archive the app (Product → Archive)
2. Upload to App Store Connect
3. Distribute via TestFlight

### App Store

Follow Apple's App Store Review Guidelines:
- Provide privacy policy
- Clearly explain microphone usage
- Background audio for legitimate voice communication
- No silent audio tricks

## Troubleshooting

### Audio Issues

- Ensure microphone permission is granted
- Check audio route in Settings
- Test with different headphones
- Verify background audio capability

### Connection Issues

- Verify gateway URL is correct
- Check API key validity
- Ensure network connectivity
- Check WebSocket logs

### Voice Detection Issues

- Adjust VAD sensitivity in Settings
- Increase silence timeout
- Test in quiet environment
- Check microphone input level

## Contributing

This is a reference implementation. Feel free to fork and customize for your needs.

## License

See LICENSE file for details.

## Support

- Issues: https://github.com/hokgt/iOSClawClient/issues
- Spec: See clawtalk-spec.txt
- OpenClaw: https://github.com/openclaw

## Acknowledgments

Built as part of the OpenClaw ecosystem for AI agent communication.
