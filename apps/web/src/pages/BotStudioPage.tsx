import React, { useState } from 'react';
import {
  Bot,
  Send,
  Sparkles,
  PhoneCall,
  Volume2,
  Image as ImageIcon,
  CheckCheck,
  User,
  ShieldCheck,
  RefreshCw,
  Zap
} from 'lucide-react';
import { api } from '../services/api.service';

interface ChatMessage {
  id: string;
  sender: 'farmer' | 'bot' | 'agronomist';
  text: string;
  mediaUrl?: string;
  audioVoiceUrl?: string;
  time: string;
  quickReplies?: string[];
  isEscalated?: boolean;
}

export const BotStudioPage: React.FC = () => {
  const [messages, setMessages] = useState<ChatMessage[]>([
    {
      id: 'm1',
      sender: 'farmer',
      text: 'Hi',
      time: '10:15 AM',
    },
    {
      id: 'm2',
      sender: 'bot',
      text: '🌱 *नमस्कार शेतकरी मित्रानो! वेलकम टू रोपवाटिका पीक आरोग्य व कृषी सल्लागार केंद्र.*\n\nखालीलपैकी एका पर्यायाचा नंबर पाठवा:\n\n1️⃣ *पिकावरील रोग/कीड तपासणी* (पानाचा फोटो पाठवा)\n2️⃣ *माझे प्रिस्क्रिप्शन व डोस चार्ट पहा*\n3️⃣ *औषधे ऑर्डर करा (1-Click Buy)*\n4️⃣ *हवामान आधारित फवारणी वेळ*\n0️⃣ *कृषितज्ज्ञांशी थेट बोला*',
      time: '10:15 AM',
      quickReplies: ['1. रोग तपासणी 📸', '2. डोस चार्ट 📋', '3. औषधे खरेदी 🛒', '0. कृषितज्ज्ञ 👨‍🌾'],
    },
  ]);

  const [inputMessage, setInputMessage] = useState('');
  const [isSynthesizing, setIsSynthesizing] = useState(false);
  const [activeAudioUrl, setActiveAudioUrl] = useState<string | null>(null);

  const handleSendMessage = (textToSend?: string) => {
    const text = textToSend || inputMessage;
    if (!text.trim()) return;

    const userMsg: ChatMessage = {
      id: `msg-${Date.now()}`,
      sender: 'farmer',
      text,
      time: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
    };

    setMessages((prev) => [...prev, userMsg]);
    if (!textToSend) setInputMessage('');

    // Simulate Bot Response Logic (mimicking backend WhatsAppBotService)
    setTimeout(() => {
      let botText = "आपला मेसेज मिळाला आहे. मुख्य मेनूसाठी 'HI' टाईप करा.";
      let quickReplies: string[] | undefined = ['HI', '1. रोग तपासणी', '2. डोस चार्ट'];
      let mediaUrl: string | undefined;
      let isEscalated = false;

      const lower = text.toLowerCase();
      if (lower === 'hi' || lower === 'hello' || lower === '1. मुख्य मेनू') {
        botText = '🌱 *नमस्कार शेतकरी मित्रानो!*\n\n1️⃣ *पिकावरील रोग/कीड तपासणी*\n2️⃣ *माझे प्रिस्क्रिप्शन व डोस चार्ट पहा*\n3️⃣ *रोपवाटिका कलम व रोप मार्गदर्शन*\n4️⃣ *हवामान आधारित फवारणी वेळ*\n0️⃣ *कृषितज्ज्ञांशी थेट बोला*';
        quickReplies = ['1. रोग तपासणी 📸', '2. डोस चार्ट 📋', '3. कलम मार्गदर्शन 🌱', '0. कृषितज्ज्ञ 👨‍🌾'];
      } else if (text.includes('1') || text.includes('रोग')) {
        botText = '📸 *पिकावरील रोग व कीड तपासणी*\n\nकृपया बाधित पानाचा किंवा पिकाचा स्पष्ट फोटो येथे पाठवा. आमचे कृषितज्ज्ञ व AI सिस्टीम तात्काळ निदान व सल्ला देतील.';
        quickReplies = ['फोटो पाठवला 📸', 'मुख्य मेनू 🏠'];
      } else if (text.includes('2') || text.includes('डोस') || text.includes('प्रिस्क्रिप्शन')) {
        botText = '📋 *प्रिस्क्रिप्शन आणि सल्ला पाहण्यासाठी आपल्या अ‍ॅपमधील Advisory Tickets विभाग तपासा.*\n\nतज्ज्ञांनी प्रमाणित केलेला सल्ला येथे उपलब्ध होईल.';
        quickReplies = ['मुख्य मेनू 🏠'];
      } else if (text.includes('3') || text.includes('कलम') || text.includes('रोप')) {
        botText = '🌱 *रोपवाटिका कलम व रोप लागवड मार्गदर्शन*\n\nकलम रोपांची निवड, आंतरमशागत आणि रोपवाटिका भेटीसाठी कृषी सल्लागारांशी थेट संपर्क साधा.';
        quickReplies = ['0. कृषितज्ज्ञ 👨‍🌾', 'मुख्य मेनू 🏠'];
      } else if (text.includes('4') || text.includes('हवामान') || text.includes('फवारणी')) {
        botText = '🌦️ *हवामान व फवारणी अनुकूलता सल्ला*\n\n🌡️ तापमान: 26.5°C | वारा: 6.2 km/h (अनुकूल)\n✅ *सुरक्षित फवारणी वेळ:* सकाळी 06:30 ते 09:30 किंवा संध्याकाळी 05:00 ते 06:45\n\n⚠️ पानांवर दव सुकल्यानंतरच फवारणी करावी.';
        quickReplies = ['डोस चार्ट पहा 📋', 'मुख्य मेनू 🏠'];
      } else if (text.includes('0') || text.includes('तज्ज्ञ') || text.includes('कॉल') || text.includes('डॉक्टर')) {
        botText = '👨‍🌾 *आपला मेसेज रोपवाटिका कृषितज्ज्ञांकडे वर्ग केला आहे.*\n\nआमचे कृषी सल्लागार पुढील 5 मिनिटांत आपल्याशी थेट संपर्क साधतील.';
        isEscalated = true;
      }

      const botMsg: ChatMessage = {
        id: `bot-${Date.now()}`,
        sender: 'bot',
        text: botText,
        mediaUrl,
        time: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
        quickReplies,
        isEscalated,
      };

      setMessages((prev) => [...prev, botMsg]);
    }, 400);
  };

  const handleSynthesizeVoice = (text: string) => {
    setIsSynthesizing(true);
    setTimeout(() => {
      setIsSynthesizing(false);
      setActiveAudioUrl('https://actions.google.com/sounds/v1/water/rain_heavy.ogg');
    }, 600);
  };

  return (
    <div style={{ display: 'grid', gridTemplateColumns: '420px 1fr', gap: '24px', height: 'calc(100vh - 140px)' }}>
      {/* WhatsApp Simulated Mobile Frame */}
      <div
        className="glass-panel"
        style={{
          display: 'flex',
          flexDirection: 'column',
          borderRadius: '24px',
          overflow: 'hidden',
          border: '2px solid rgba(16, 185, 129, 0.3)',
          background: '#0b141a',
        }}
      >
        {/* Mobile App Bar */}
        <div
          style={{
            padding: '14px 18px',
            background: '#202c33',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            borderBottom: '1px solid rgba(255,255,255,0.08)',
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
            <div
              style={{
                width: '38px',
                height: '38px',
                borderRadius: '50%',
                background: 'linear-gradient(135deg, #10b981, #047857)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
            >
              <Bot size={20} color="#ffffff" />
            </div>
            <div>
              <div style={{ fontSize: '14px', fontWeight: 700, color: '#e9edef' }}>
                ROPVATIKA Agri Bot 🟢
              </div>
              <div style={{ fontSize: '11px', color: '#8696a0' }}>
                Official WhatsApp Business AI
              </div>
            </div>
          </div>

          <button
            onClick={() => setMessages([messages[0], messages[1]])}
            style={{ background: 'transparent', border: 'none', color: '#8696a0', cursor: 'pointer' }}
            title="Reset Conversation"
          >
            <RefreshCw size={16} />
          </button>
        </div>

        {/* Chat Feed */}
        <div
          style={{
            flex: 1,
            padding: '16px',
            overflowY: 'auto',
            display: 'flex',
            flexDirection: 'column',
            gap: '12px',
            backgroundImage: 'radial-gradient(rgba(255,255,255,0.03) 1px, transparent 1px)',
            backgroundSize: '16px 16px',
          }}
        >
          {messages.map((msg) => (
            <div
              key={msg.id}
              style={{
                alignSelf: msg.sender === 'farmer' ? 'flex-end' : 'flex-start',
                maxWidth: '84%',
                background: msg.sender === 'farmer' ? '#005c4b' : '#202c33',
                padding: '10px 14px',
                borderRadius: msg.sender === 'farmer' ? '12px 12px 2px 12px' : '12px 12px 12px 2px',
                color: '#e9edef',
                fontSize: '13px',
                lineHeight: 1.45,
                boxShadow: '0 2px 4px rgba(0,0,0,0.2)',
              }}
            >
              <div style={{ whiteSpace: 'pre-wrap' }}>{msg.text}</div>

              {msg.mediaUrl && (
                <div style={{ marginTop: '8px' }}>
                  <img
                    src={msg.mediaUrl}
                    alt="Prescription Chart"
                    style={{ width: '100%', borderRadius: '8px', border: '1px solid rgba(255,255,255,0.1)' }}
                  />
                </div>
              )}

              {msg.isEscalated && (
                <div
                  style={{
                    marginTop: '8px',
                    padding: '8px',
                    background: 'rgba(239, 68, 68, 0.2)',
                    borderRadius: '6px',
                    border: '1px solid rgba(239, 68, 68, 0.4)',
                    fontSize: '11px',
                    color: '#f87171',
                    display: 'flex',
                    alignItems: 'center',
                    gap: '6px',
                  }}
                >
                  <PhoneCall size={13} /> Ticket Escalated to Human Agronomist Desk
                </div>
              )}

              <div
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'flex-end',
                  gap: '4px',
                  marginTop: '4px',
                  fontSize: '10px',
                  color: '#8696a0',
                }}
              >
                <span>{msg.time}</span>
                {msg.sender === 'farmer' && <CheckCheck size={13} color="#53bdeb" />}
              </div>

              {/* Quick Reply Buttons */}
              {msg.quickReplies && (
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px', marginTop: '10px' }}>
                  {msg.quickReplies.map((btn, idx) => (
                    <button
                      key={idx}
                      onClick={() => handleSendMessage(btn)}
                      style={{
                        padding: '5px 10px',
                        background: '#111b21',
                        border: '1px solid rgba(16, 185, 129, 0.4)',
                        borderRadius: '16px',
                        color: '#10b981',
                        fontSize: '11px',
                        fontWeight: 600,
                        cursor: 'pointer',
                      }}
                    >
                      {btn}
                    </button>
                  ))}
                </div>
              )}
            </div>
          ))}
        </div>

        {/* Input Bar */}
        <div
          style={{
            padding: '12px 14px',
            background: '#202c33',
            display: 'flex',
            alignItems: 'center',
            gap: '10px',
            borderTop: '1px solid rgba(255,255,255,0.08)',
          }}
        >
          <input
            type="text"
            className="input-field"
            placeholder="Type WhatsApp message (e.g. 1, 2, 3, 0)..."
            value={inputMessage}
            onChange={(e) => setInputMessage(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && handleSendMessage()}
            style={{ background: '#2a3942', border: 'none', color: '#e9edef' }}
          />
          <button
            onClick={() => handleSendMessage()}
            className="btn btn-primary"
            style={{ padding: '10px 14px', borderRadius: '50%' }}
          >
            <Send size={15} />
          </button>
        </div>
      </div>

      {/* Bot Controls & Live TTS Speech Synthesizer */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: '20px' }}>
        {/* Capability Overview */}
        <div className="glass-panel" style={{ padding: '24px' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
            <Zap size={22} color="var(--emerald-500)" />
            <h3 style={{ fontSize: '18px', fontWeight: 800 }}>Automated WhatsApp Bot Capabilities</h3>
          </div>
          <p style={{ color: 'var(--text-secondary)', fontSize: '13.5px', marginTop: '6px' }}>
            Two-way conversational AI state machine handling 24/7 farmer intake, prescription lookups, and instant consultant escalation.
          </p>

          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: '14px', marginTop: '18px' }}>
            <div style={{ padding: '14px', background: 'rgba(30, 41, 59, 0.6)', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
              <div style={{ fontWeight: 700, color: 'var(--emerald-500)', fontSize: '13.5px' }}>
                📸 Disease Intake & Leaf Photo
              </div>
              <div style={{ fontSize: '12px', color: 'var(--text-secondary)', marginTop: '4px' }}>
                Accepts incoming WhatsApp image attachments, runs AI vision pre-check, and queues ticket in Triage Desk.
              </div>
            </div>

            <div style={{ padding: '14px', background: 'rgba(30, 41, 59, 0.6)', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
              <div style={{ fontWeight: 700, color: 'var(--emerald-500)', fontSize: '13.5px' }}>
                📋 Dosage Charts & 1-Click Buy
              </div>
              <div style={{ fontSize: '12px', color: 'var(--text-secondary)', marginTop: '4px' }}>
                Returns active verified prescriptions with dosage infographics and 1-click cart links.
              </div>
            </div>

            <div style={{ padding: '14px', background: 'rgba(30, 41, 59, 0.6)', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
              <div style={{ fontWeight: 700, color: 'var(--emerald-500)', fontSize: '13.5px' }}>
                🌦️ Micro-Weather Spray Timing
              </div>
              <div style={{ fontSize: '12px', color: 'var(--text-secondary)', marginTop: '4px' }}>
                Computes optimal spraying hours for the farmer's taluka/district based on wind speed and dew.
              </div>
            </div>

            <div style={{ padding: '14px', background: 'rgba(30, 41, 59, 0.6)', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
              <div style={{ fontWeight: 700, color: 'var(--emerald-500)', fontSize: '13.5px' }}>
                👨‍🌾 Consultant Escalation
              </div>
              <div style={{ fontSize: '12px', color: 'var(--text-secondary)', marginTop: '4px' }}>
                Option 0 triggers high-priority visual alert in the Agronomist Web Console with instant WebRTC call bridge.
              </div>
            </div>
          </div>
        </div>

        {/* Vernacular Marathi Text-to-Speech Audio Preview */}
        <div className="glass-panel" style={{ padding: '24px' }}>
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
              <Volume2 size={20} color="var(--emerald-500)" />
              <h3 style={{ fontSize: '16.5px', fontWeight: 800 }}>Vernacular Marathi Speech Synthesizer</h3>
            </div>
            <span className="badge badge-emerald">Language: mr-IN (मराठी)</span>
          </div>

          <p style={{ color: 'var(--text-secondary)', fontSize: '13px', marginTop: '6px' }}>
            Converts agronomist written prescriptions into soothing voice notes for illiterate or busy farmers in the field.
          </p>

          <div
            style={{
              marginTop: '16px',
              padding: '16px',
              background: '#0f172a',
              borderRadius: 'var(--radius-md)',
              border: '1px solid var(--border)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
            }}
          >
            <div>
              <div style={{ fontSize: '12px', color: 'var(--text-muted)' }}>MARATHI VOICE ADVISORY TEST:</div>
              <div style={{ fontSize: '13.5px', fontWeight: 600, color: '#f8fafc', marginTop: '4px' }}>
                "नमस्कार शेतकरी मित्र, पिकाच्या आरोग्यासाठी तज्ज्ञांचा प्रमाणित सल्ला अ‍ॅपमध्ये उपलब्ध आहे."
              </div>
            </div>

            <button
              onClick={() => handleSynthesizeVoice('नमस्कार रमेशजी')}
              className="btn btn-primary"
              style={{ padding: '8px 16px', fontSize: '12px' }}
              disabled={isSynthesizing}
            >
              {isSynthesizing ? 'Synthesizing...' : 'Play Marathi Voice 🎙️'}
            </button>
          </div>

          {activeAudioUrl && (
            <div style={{ marginTop: '12px', padding: '10px 14px', background: 'rgba(16, 185, 129, 0.1)', borderRadius: 'var(--radius-sm)', border: '1px solid rgba(16, 185, 129, 0.3)', display: 'flex', alignItems: 'center', gap: '8px', fontSize: '12px', color: 'var(--emerald-500)' }}>
              <Volume2 size={15} /> Playing synthesized Marathi advisory audio note (6.5s)
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
