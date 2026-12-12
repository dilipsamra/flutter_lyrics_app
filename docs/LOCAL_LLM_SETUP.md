# Running the translator on your own Mac mini (free, private)

The app talks to any **OpenAI-compatible** chat endpoint. [Ollama](https://ollama.com)
provides one, so a Mac mini on your home network can do the song translation with no API
key, no rate limits, and no data leaving your network.

> Status: optional. The app works today with the free Gemini key (see README).
> Switching to local is a `.env` change only; no code changes are needed.

## 1. Hardware & model choice

Punjabi is a low-resource language for small models. Bigger models are clearly better here.

| Mac mini RAM | Model | Pull command | Notes |
|---|---|---|---|
| 16 GB | Gemma 3 12B | `ollama pull gemma3:12b` | Minimum for usable Punjabi. ~8 GB download |
| 24–32 GB | Gemma 3 27B | `ollama pull gemma3:27b` | Recommended. Noticeably better slang/idiom handling |
| 64 GB+ | Any 70B-class multilingual model | see ollama.com/library | Best quality, slower |

Model lineups change often, so check [ollama.com/library](https://ollama.com/library) for
newer multilingual models (Gemma, Qwen, Llama families) and compare them on a few songs you
know well. Avoid models under ~8B parameters: they tend to produce fluent but wrong
translations.

Expect roughly 20–90 s per song on Apple Silicon (first time only; results are cached on
the phone).

## 2. Install Ollama on the Mac mini

```bash
brew install ollama          # or download the app from https://ollama.com/download
ollama pull gemma3:12b       # or gemma3:27b
ollama run gemma3:12b "Translate to English: mainu tere naal pyaar ho gaya"   # smoke test
```

## 3. Make it reachable from your phone

By default Ollama only listens on `localhost`. Expose it to your LAN:

**If using the Ollama menu-bar app:**
```bash
launchctl setenv OLLAMA_HOST 0.0.0.0
# then quit and reopen Ollama
```

**If running `ollama serve` via Homebrew:**
```bash
OLLAMA_HOST=0.0.0.0 ollama serve
# or persistently: brew services start ollama, after adding OLLAMA_HOST to its plist
```

Find the Mac mini's hostname: **System Settings → General → Sharing → Local hostname**
(e.g. `mac-mini.local`).

Test from another machine on the same Wi-Fi:
```bash
curl http://mac-mini.local:11434/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"gemma3:12b","messages":[{"role":"user","content":"Say hi"}]}'
```

**Keep it awake:** System Settings → Energy → enable *Prevent automatic sleeping when the
display is off*, and add Ollama to **Login Items** so it starts after reboots.

> ⚠️ Ollama has **no authentication**. Never port-forward 11434 to the internet. For access
> away from home, use [Tailscale](https://tailscale.com) (free for personal use) and point the
> app at the Mac mini's Tailscale name instead.

## 4. Point the app at it

In `.env`:
```
LLM_BASE_URL=http://mac-mini.local:11434/v1/
LLM_MODEL=gemma3:12b
# LLM_API_KEY not needed for local hosts (.local, 192.168.x, 10.x, Tailscale 100.x / .ts.net)
```

Then rebuild the app (`.env` is bundled at build time).

## 5. Allow plain-HTTP local traffic in the app

Ollama serves `http://`, which mobile platforms block by default.

**iOS**: `ios/Runner/Info.plist`, inside the top-level `<dict>`:
```xml
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSAllowsLocalNetworking</key>
  <true/>
</dict>
<key>NSLocalNetworkUsageDescription</key>
<string>Connects to your translation server on the local network.</string>
```
(For a Tailscale `100.x` address, also add an `NSExceptionDomains` entry or use Tailscale's
HTTPS certificates.)

**Android**: `android/app/src/main/AndroidManifest.xml`, on `<application>`:
```xml
android:usesCleartextTraffic="true"
```
(Stricter: a `network_security_config.xml` that allows cleartext only for your Mac mini's host.)

**macOS app**: `macos/Runner/DebugProfile.entitlements` **and** `Release.entitlements` need:
```xml
<key>com.apple.security.network.client</key>
<true/>
```
Note: this key is currently missing, so the macOS build can't reach *any* API (Spotify
included) until it's added.

## 6. Verify

1. Open a Punjabi song and tap **See English meaning**.
2. The progress banner should say "Working out the meaning with gemma3:12b…".
3. The footer should read `Translation: AI (gemma3:12b)`.

To compare providers on the same song, use **⋮ → Re-translate (higher quality)** after changing
`.env` and rebuilding.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Rough word-by-word output + "Network error" | Phone can't reach Mac mini: check `OLLAMA_HOST`, same Wi-Fi, iOS ATS / Android cleartext settings |
| "Model only translated N% of lines" | Model too small or context too short: use a bigger model, or set `OLLAMA_CONTEXT_LENGTH=8192` before starting Ollama |
| "Model reply was not JSON" | Same as above; small models drift from the format |
| Timeouts on long songs | First request loads the model into RAM (slow); retry. Long songs are split into chunks of 80 lines |
