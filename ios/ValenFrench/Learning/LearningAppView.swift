import SwiftUI
import WebKit
import AVFoundation
import Security
import UIKit

/// SwiftUI host for the bundled, offline-first learning interface. No remote page is loaded.
struct LearningAppView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let controller = WKUserContentController()
        controller.add(context.coordinator, name: "learningNative")
        let voices = AVSpeechSynthesisVoice.speechVoices().map { ["name": $0.name, "lang": $0.language, "voiceURI": $0.identifier] }
        let voiceData = (try? JSONSerialization.data(withJSONObject: voices)) ?? Data("[]".utf8)
        let js = "window.__appleVoices = \(String(decoding: voiceData, as: UTF8.self));\n" + Self.bridge
        controller.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let config = WKWebViewConfiguration()
        config.userContentController = controller
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 0.949, green: 0.973, blue: 0.957, alpha: 1)
        // 页面自己用 env(safe-area-inset-*) 接管安全区；关掉 WebView 的自动 inset，避免双重留白。
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.navigationDelegate = context.coordinator
        context.coordinator.web = web
        context.coordinator.synthesizer.delegate = context.coordinator
        if let url = Bundle.main.url(forResource: "LearningApp", withExtension: "html") {
            web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        return web
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        coordinator.cancel()
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "learningNative")
    }

    // Native-backed Web Speech API surface used only by the local learning UI.
    static let bridge = #"""
    (() => {
      let serial=0, active=null, pending=new Map();
      const post = body => window.webkit.messageHandlers.learningNative.postMessage(body);
      class Utterance { constructor(text){ this.text=text; this.rate=1; } }
      const speech={ getVoices:()=>window.__appleVoices||[],
        speak(u){const id=String(++serial);active={id,u};post({type:'speak',id,text:u.text,lang:u.lang||'fr-FR',voice:u.voice?.voiceURI||'',rate:u.rate||1});},
        cancel(){active=null;post({type:'cancel'});},pause(){post({type:'pause'});},resume(){post({type:'resume'});},
        addEventListener(){},removeEventListener(){} };
      Object.defineProperty(window,'SpeechSynthesisUtterance',{value:Utterance,configurable:true});
      Object.defineProperty(window,'speechSynthesis',{value:speech,configurable:true});
      window.__appleSpeechEvent=(id,event,index,error)=>{if(active?.id!==id)return;const u=active.u;
        if(event==='start')u.onstart?.(); if(event==='boundary')u.onboundary?.({charIndex:index});
        if(event==='end'){active=null;u.onend?.();} if(event==='error'){active=null;u.onerror?.({error:error||'native-error'});} };
      window.__nativeReply=(id,payload)=>{const p=pending.get(id);if(!p)return;pending.delete(id);payload.error?p.reject(new Error(payload.error)):p.resolve(payload);};
      window.learningNativeRequest=(type,data={})=>new Promise((resolve,reject)=>{const id='r'+(++serial);pending.set(id,{resolve,reject});post({type,id,...data});});
      document.addEventListener('click',async e=>{
        const el=e.target.closest?.('[data-act]');if(!el||!window.BVApp)return;
        if(el.dataset.act==='save-api'){
          e.preventDefault();e.stopImmediatePropagation();
          const key=document.querySelector('#api-key')?.value||'';
          if(key!=='__native_keychain__')await window.learningNativeRequest('saveKey',{key});
          BVApp.action('save-api',{dataset:{}});
          const status=await window.learningNativeRequest('keyStatus');BVApp.state.apiKey=status.configured?'__native_keychain__':'';BVApp.render();
        }
        if(el.dataset.act==='export-records'){
          e.preventDefault();e.stopImmediatePropagation();
          const archive=BVPlanner.archive(BVApp.profile(),BVApp.db.student);
          window.learningNativeRequest('export',{text:JSON.stringify(archive,null,2)});
        }
      },true);
      const originalFetch=window.fetch.bind(window);
      window.fetch=async(input,options={})=>{
        const url=String(input);if(!url.endsWith('/chat/completions'))return originalFetch(input,options);
        if(options.signal?.aborted)throw new DOMException('Aborted','AbortError');
        const result=await window.learningNativeRequest('model',{url,body:options.body});
        if(options.signal?.aborted)throw new DOMException('Aborted','AbortError');
        return {ok:result.status>=200&&result.status<300,status:result.status,json:async()=>JSON.parse(result.body)};
      };
      document.addEventListener('DOMContentLoaded',async()=>{
        const status=await window.learningNativeRequest('keyStatus');
        if(window.BVApp){BVApp.state.apiKey=status.configured?'__native_keychain__':'';
          if(!BVApp.db.appleMigration){const raw=await window.learningNativeRequest('legacy');
            const p=BVApp.db.profiles.Bella, time=x=>(Number(x)||0)*1000;
            for(const [id,r] of Object.entries(raw.french_memory_v2||{}))if(BVApp.modules.enavant.points.concat(BVApp.modules.simple.points).some(i=>i.id===id)&&!p.memory[id])p.memory[id]={stage:r.stage,lastReview:time(r.lastReview),dueAt:time(r.dueAt)};
            const old=raw.science_memory_v1||{};
            for(const m of [BVApp.modules.bio,BVApp.modules.chem])for(const item of [...m.points,...m.formulas]){const r=old[item.kind==='formula'?'f'+item.rawId:item.sourceId];if(r&&!p.memory[item.id])p.memory[item.id]={stage:r.stage,lastReview:time(r.lastReview),dueAt:time(r.dueAt)};}
            for(const [id,r] of Object.entries(raw.french_verb_memory_v1||{}))p.verbMemory[id]={...r,lastReview:time(r.lastReview),dueAt:time(r.dueAt)};
            BVApp.db.appleMigration={version:1,time:Date.now()};
          }BVApp.render();}
        const style=document.createElement('style');style.textContent='html,body{background:var(--bg)!important}.guide,.devicebar{display:none!important}.workspace{display:block;margin:0;padding:0;max-width:none}.phone{height:100dvh!important;min-height:0!important;border:0;border-radius:0;box-shadow:none;max-width:none;background:var(--bg)}.app-header{height:calc(56px + env(safe-area-inset-top))!important;padding-top:calc(6px + env(safe-area-inset-top))}.scroll-body:last-child{padding-bottom:calc(14px + env(safe-area-inset-bottom))}';document.head.append(style);
      });
    })();
    """#

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate, AVSpeechSynthesizerDelegate {
        weak var web: WKWebView?
        let synthesizer = AVSpeechSynthesizer()
        private var utterances: [ObjectIdentifier: String] = [:]
        private var requests: [String: URLSessionDataTask] = [:]
        private var interruption: NSObjectProtocol?
        override init() {
            super.init()
            interruption = NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] _ in
                self?.synthesizer.pauseSpeaking(at: .immediate)
                self?.web?.evaluateJavaScript("if(window.BVApp?.state.speech) BVApp.action('audio-pause',{dataset:{}});", completionHandler: nil)
            }
        }
        deinit { if let interruption { NotificationCenter.default.removeObserver(interruption) } }
        func cancel() { utterances.removeAll(); synthesizer.stopSpeaking(at: .immediate); requests.values.forEach { $0.cancel() }; requests.removeAll() }
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, message.webView?.url?.isFileURL == true,
                  let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
            let id = body["id"] as? String ?? ""
            switch type {
            case "speak":
                utterances.removeAll(); synthesizer.stopSpeaking(at: .immediate)
                let text = body["text"] as? String ?? "", lang = body["lang"] as? String ?? "fr-FR"
                guard !text.isEmpty, let voice = AVSpeechSynthesisVoice(identifier: body["voice"] as? String ?? "") ?? AVSpeechSynthesisVoice(language: lang), voice.language.prefix(2) == lang.prefix(2) else { event(id, "error", error: "voice-unavailable"); return }
                do { try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers]); try AVAudioSession.sharedInstance().setActive(true) }
                catch { event(id, "error", error: "audio-session"); return }
                let u = AVSpeechUtterance(string: text); u.voice = voice
                u.rate = min(AVSpeechUtteranceMaximumSpeechRate, max(AVSpeechUtteranceMinimumSpeechRate, Float(body["rate"] as? Double ?? 1) * 0.46))
                utterances[ObjectIdentifier(u)] = id; synthesizer.speak(u)
            case "cancel": utterances.removeAll(); synthesizer.stopSpeaking(at: .immediate)
            case "pause": synthesizer.pauseSpeaking(at: .immediate)
            case "resume": synthesizer.continueSpeaking()
            case "keyStatus":
                if LearningKeychain.get().isEmpty, let old = UserDefaults.standard.string(forKey: "coach_api_key"), !old.isEmpty, LearningKeychain.set(old) { UserDefaults.standard.removeObject(forKey: "coach_api_key") }
                reply(id, ["configured": !LearningKeychain.get().isEmpty])
            case "legacy":
                var payload: [String: Any] = [:]
                for key in ["french_memory_v2", "science_memory_v1", "french_verb_memory_v1"] {
                    if let data = UserDefaults.standard.data(forKey: key), let object = try? JSONSerialization.jsonObject(with: data) { payload[key] = object }
                }
                reply(id, payload)
            case "export":
                guard let text = body["text"] as? String, let data = text.data(using: .utf8) else { return }
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("Bella_Valen_Learning_Backup.json")
                do { try data.write(to: url, options: .atomic)
                    let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                    sheet.popoverPresentationController?.sourceView = web
                    web?.window?.rootViewController?.present(sheet, animated: true)
                } catch { reply(id, ["error": "备份导出失败"]) }
            case "saveKey": if LearningKeychain.set(body["key"] as? String ?? "") { reply(id, ["saved": true]) } else { reply(id, ["error": "Keychain 保存失败，请重试"]) }
            case "model": modelRequest(id: id, body: body)
            default: break
            }
        }
        private func reply(_ id: String, _ payload: [String: Any]) {
            guard let data = try? JSONSerialization.data(withJSONObject: [id, payload] as [Any]), let json = String(data: data, encoding: .utf8) else { return }
            DispatchQueue.main.async { [weak self] in self?.web?.evaluateJavaScript("window.__nativeReply(...\(json))", completionHandler: nil) }
        }
        private func modelRequest(id: String, body: [String: Any]) {
            guard let raw = body["url"] as? String, let url = URL(string: raw), url.scheme == "https", url.user == nil, url.password == nil,
                  let text = body["body"] as? String, let data = text.data(using: .utf8), data.count < 256_000 else { reply(id, ["error": "无效的模型请求"]); return }
            let key = LearningKeychain.get()
            guard !key.isEmpty else { reply(id, ["error": "请先配置 API Key"]); return }
            var req = URLRequest(url: url); req.httpMethod = "POST"; req.httpBody = data; req.timeoutInterval = 30
            req.setValue("application/json", forHTTPHeaderField: "Content-Type"); req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
            let task = URLSession.shared.dataTask(with: req) { [weak self] data, response, error in
                DispatchQueue.main.async { self?.requests.removeValue(forKey: id) }
                if error != nil { self?.reply(id, ["error": "模型连接失败，请检查网络或配置"]); return }
                self?.reply(id, ["status": (response as? HTTPURLResponse)?.statusCode ?? 500, "body": String(data: data ?? Data(), encoding: .utf8) ?? ""])
            }
            requests[id] = task; task.resume()
        }
        private func event(_ id: String, _ type: String, index: Int = 0, error: String = "") {
            guard let d = try? JSONSerialization.data(withJSONObject: [id, type, index, error] as [Any]), let args = String(data: d, encoding: .utf8) else { return }
            web?.evaluateJavaScript("window.__appleSpeechEvent(...\(args))", completionHandler: nil)
        }
        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) { if let id = utterances[ObjectIdentifier(utterance)] { event(id, "start") } }
        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) { if let id = utterances[ObjectIdentifier(utterance)] { event(id, "boundary", index: characterRange.location) } }
        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { if let id = utterances.removeValue(forKey: ObjectIdentifier(utterance)) { event(id, "end") } }
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) { decisionHandler(navigationAction.request.url?.isFileURL == true ? .allow : .cancel) }
    }
}

enum LearningKeychain {
    private static var query: [String: Any] { [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "BellaValenLearning", kSecAttrAccount as String: "model-api-key"] }
    static func get() -> String { var q = query; q[kSecReturnData as String] = true; q[kSecMatchLimit as String] = kSecMatchLimitOne; var result: CFTypeRef?; guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return "" }; return String(decoding: data, as: UTF8.self) }
    @discardableResult static func set(_ value: String) -> Bool {
        if value.isEmpty { let status = SecItemDelete(query as CFDictionary); return status == errSecSuccess || status == errSecItemNotFound }
        let data = Data(value.utf8)
        let updated = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if updated == errSecSuccess { return true }
        guard updated == errSecItemNotFound else { return false }
        var q = query; q[kSecValueData as String] = data; q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
}
