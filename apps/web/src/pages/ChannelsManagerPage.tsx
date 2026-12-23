import React, { useState } from 'react';
import { Radio, Plus, Send, TrendingUp, CloudSun } from 'lucide-react';
import { api } from '../services/api.service';

export const ChannelsManagerPage: React.FC = () => {
  const [selectedChannelId, setSelectedChannelId] = useState('chan-1');
  const [announcementText, setAnnouncementText] = useState('');
  const [posting, setPosting] = useState(false);

  const channels = [
    {
      id: 'chan-1',
      name: 'Maharashtra APMC Mandi Bhav',
      category: 'Market Rates',
      subscribers: 3420,
      description: 'Official daily morning and evening auction rates for Tomato, Onion, Grapes, and Cotton.',
    },
    {
      id: 'chan-2',
      name: 'Weather & Spraying Advisory',
      category: 'Weather Radar',
      subscribers: 2890,
      description: 'Localized precipitation forecasts, wind speeds, and safe chemical spraying window alerts.',
    },
    {
      id: 'chan-3',
      name: 'Pest Alert & IPM Strategy',
      category: 'Crop Protection',
      subscribers: 1740,
      description: 'Integrated pest management protocols and weekly biological control updates.',
    },
  ];

  const handlePost = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!announcementText.trim()) return;
    setPosting(true);
    try {
      await api.postChannelAnnouncement(selectedChannelId, announcementText);
      alert('Broadcast post published successfully to all subscribers!');
      setAnnouncementText('');
    } catch (err: any) {
      alert(`Post failed: ${err.message}`);
    } finally {
      setPosting(false);
    }
  };

  return (
    <div style={{ display: 'grid', gridTemplateColumns: '1fr 1.4fr', gap: '24px' }}>
      {/* Channels List */}
      <div className="glass-panel" style={{ padding: '24px' }}>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '18px' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
            <Radio size={20} color="var(--emerald-500)" />
            <h3 style={{ fontSize: '16px', fontWeight: 700 }}>Broadcast Channels</h3>
          </div>
          <button className="btn btn-secondary" style={{ padding: '6px 12px', fontSize: '12px' }}>
            <Plus size={14} /> New Channel
          </button>
        </div>

        <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
          {channels.map((chan) => (
            <div
              key={chan.id}
              onClick={() => setSelectedChannelId(chan.id)}
              style={{
                padding: '16px',
                background: selectedChannelId === chan.id ? 'rgba(16, 185, 129, 0.15)' : '#1e293b',
                border: selectedChannelId === chan.id ? '1px solid var(--emerald-500)' : '1px solid var(--border)',
                borderRadius: 'var(--radius-md)',
                cursor: 'pointer',
                transition: 'all 0.15s ease',
              }}
            >
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                <h4 style={{ fontSize: '14.5px', fontWeight: 700, color: 'var(--text-primary)' }}>{chan.name}</h4>
                <span className="badge badge-emerald">{chan.category}</span>
              </div>
              <p style={{ fontSize: '12.5px', color: 'var(--text-secondary)', marginTop: '4px' }}>
                {chan.description}
              </p>
              <div style={{ fontSize: '11.5px', color: 'var(--text-muted)', marginTop: '8px', fontWeight: 600 }}>
                👥 {chan.subscribers.toLocaleString()} Active Farmer Subscribers
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* Broadcast Publisher */}
      <div className="glass-panel" style={{ padding: '24px' }}>
        <h3 style={{ fontSize: '16px', fontWeight: 700, marginBottom: '6px' }}>
          Publish Channel Announcement
        </h3>
        <p style={{ fontSize: '13px', color: 'var(--text-secondary)', marginBottom: '20px' }}>
          Posts published here will instantly show in the subscriber feed on the farmer mobile app with push alert.
        </p>

        <form onSubmit={handlePost} style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
          {/* Quick Template Fillers */}
          <div style={{ display: 'flex', gap: '8px', flexWrap: 'wrap' }}>
            <button
              type="button"
              className="btn btn-secondary"
              style={{ padding: '6px 12px', fontSize: '12px' }}
              onClick={() =>
                setAnnouncementText(
                  '📊 [APMC JUNNAR MARKET RATES]\n🍅 Tomato 20kg: ₹380 - ₹440\n🧅 Onion (Red): ₹1,800 - ₹2,200/q\n🫑 Capsicum: ₹35 - ₹45/kg\nArrivals steady. Good demand from South buyers.'
                )
              }
            >
              <TrendingUp size={14} color="var(--emerald-500)" /> Insert Mandi Rate Template
            </button>
            <button
              type="button"
              className="btn btn-secondary"
              style={{ padding: '6px 12px', fontSize: '12px' }}
              onClick={() =>
                setAnnouncementText(
                  '⛅ [WEATHER BULLETIN 24-48 HRS]\nScattered light rain expected across Junnar & Khed talukas. Ideal window for fungicide application: Tomorrow morning 6:30 AM - 9:30 AM before wind speed rises.'
                )
              }
            >
              <CloudSun size={14} color="var(--accent-gold)" /> Insert Weather Alert
            </button>
          </div>

          <textarea
            className="input-field"
            rows={8}
            placeholder="Type channel post in Marathi, Hindi, or English..."
            value={announcementText}
            onChange={(e) => setAnnouncementText(e.target.value)}
            required
          />

          <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
            <button type="submit" className="btn btn-primary" disabled={posting}>
              <Send size={16} />
              {posting ? 'Publishing...' : 'Dispatch Broadcast to Channel'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
