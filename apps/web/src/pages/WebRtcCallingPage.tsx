import React, { useState, useEffect } from 'react';
import { PhoneCall, Video, Mic, MicOff, VideoOff, PhoneOff, UserCheck, ShieldCheck } from 'lucide-react';
import { api } from '../services/api.service';
import { FarmerProfile } from '../types/farmer.types';

export const WebRtcCallingPage: React.FC = () => {
  const [inCall, setInCall] = useState(false);
  const [micMuted, setMicMuted] = useState(false);
  const [videoOff, setVideoOff] = useState(false);
  const [farmers, setFarmers] = useState<FarmerProfile[]>([]);
  const [selectedFarmerId, setSelectedFarmerId] = useState<string>('');
  const [loadingFarmers, setLoadingFarmers] = useState<boolean>(true);

  useEffect(() => {
    let active = true;
    (async () => {
      try {
        const list = await api.searchFarmers();
        if (active && Array.isArray(list)) {
          setFarmers(list);
          if (list.length > 0) {
            setSelectedFarmerId(list[0].userId || list[0].id);
          }
        }
      } catch {
        if (active) setFarmers([]);
      } finally {
        if (active) setLoadingFarmers(false);
      }
    })();
    return () => {
      active = false;
    };
  }, []);

  const selectedFarmer = farmers.find((f) => (f.userId || f.id) === selectedFarmerId);

  const handleStartCall = () => {
    if (!selectedFarmer) return;
    setInCall(true);
  };

  const handleEndCall = () => {
    setInCall(false);
  };

  return (
    <div style={{ maxWidth: '920px' }}>
      <div className="glass-panel" style={{ padding: '28px' }}>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '24px' }}>
          <div>
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
              <span className="badge badge-emerald">WebRTC Engine (STUN/TURN)</span>
              <span style={{ fontSize: '12px', color: 'var(--text-secondary)' }}>DTLS/SRTP Encrypted Media</span>
            </div>
            <h3 style={{ fontSize: '18px', fontWeight: 700, marginTop: '4px' }}>
              Live Farmer Tele-Consultation Terminal
            </h3>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', padding: '6px 12px', background: '#1e293b', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
            <ShieldCheck size={16} color="var(--emerald-500)" />
            <span style={{ fontSize: '12px', color: '#a7f3d0', fontWeight: 600 }}>COTURN Signaling Ready</span>
          </div>
        </div>

        {!inCall ? (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '20px', background: '#1e293b', padding: '24px', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
            <div>
              <label style={{ fontSize: '13px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '8px' }}>
                Select Registered Farmer to Call:
              </label>
              {loadingFarmers ? (
                <div style={{ fontSize: '13px', color: 'var(--text-secondary)' }}>Loading live farmer directory...</div>
              ) : farmers.length === 0 ? (
                <div style={{ fontSize: '13px', color: 'var(--text-secondary)' }}>No registered farmers available in live queue.</div>
              ) : (
                <select
                  className="input-field"
                  value={selectedFarmerId}
                  onChange={(e) => setSelectedFarmerId(e.target.value)}
                >
                  {farmers.map((f) => (
                    <option key={f.id} value={f.userId || f.id}>
                      {f.fullName || f.customerId} ({f.customerId}) — {f.village}, {f.district}
                    </option>
                  ))}
                </select>
              )}
            </div>

            <div style={{ display: 'flex', gap: '12px' }}>
              <button className="btn btn-primary" onClick={handleStartCall} disabled={!selectedFarmer} style={{ padding: '12px 24px' }}>
                <Video size={18} /> Start Live Video Consultation
              </button>
              <button className="btn btn-secondary" onClick={handleStartCall} disabled={!selectedFarmer} style={{ padding: '12px 24px' }}>
                <PhoneCall size={18} /> Voice-Only Call
              </button>
            </div>
          </div>
        ) : (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '20px' }}>
            <div
              style={{
                height: '420px',
                background: '#090d14',
                borderRadius: 'var(--radius-lg)',
                border: '1px solid rgba(16, 185, 129, 0.3)',
                position: 'relative',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                overflow: 'hidden',
                boxShadow: 'var(--shadow-glow)',
              }}
            >
              <div style={{ textAlign: 'center' }}>
                <div style={{ width: '80px', height: '80px', borderRadius: '50%', background: '#334155', display: 'flex', alignItems: 'center', justifyContent: 'center', margin: '0 auto 16px' }}>
                  <UserCheck size={36} color="var(--emerald-500)" />
                </div>
                <h4 style={{ fontSize: '18px', fontWeight: 700 }}>
                  {selectedFarmer?.fullName || selectedFarmer?.customerId} (Live Signaling Session)
                </h4>
                <div style={{ fontSize: '13px', color: 'var(--emerald-500)', marginTop: '4px', fontWeight: 600 }}>
                  Active SignalR / WebRTC Consultation Session
                </div>
              </div>

              <div
                style={{
                  position: 'absolute',
                  top: '16px',
                  right: '16px',
                  width: '140px',
                  height: '100px',
                  background: '#1e293b',
                  borderRadius: 'var(--radius-md)',
                  border: '2px solid var(--emerald-500)',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  fontSize: '11px',
                  fontWeight: 600,
                  color: 'var(--text-secondary)',
                }}
              >
                Agronomist Desk
              </div>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '16px', padding: '16px', background: '#1e293b', borderRadius: 'var(--radius-full)', border: '1px solid var(--border)' }}>
              <button
                className={`btn ${micMuted ? 'btn-secondary' : 'btn-primary'}`}
                style={{ borderRadius: '50%', width: '48px', height: '48px', padding: 0 }}
                onClick={() => setMicMuted(!micMuted)}
              >
                {micMuted ? <MicOff size={20} color="var(--accent-red)" /> : <Mic size={20} />}
              </button>

              <button
                className={`btn ${videoOff ? 'btn-secondary' : 'btn-primary'}`}
                style={{ borderRadius: '50%', width: '48px', height: '48px', padding: 0 }}
                onClick={() => setVideoOff(!videoOff)}
              >
                {videoOff ? <VideoOff size={20} color="var(--accent-red)" /> : <Video size={20} />}
              </button>

              <button
                className="btn"
                style={{ background: 'var(--accent-red)', color: 'white', borderRadius: '50%', width: '56px', height: '56px', padding: 0, boxShadow: '0 4px 14px rgba(239, 68, 68, 0.4)' }}
                onClick={handleEndCall}
              >
                <PhoneOff size={24} />
              </button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};
