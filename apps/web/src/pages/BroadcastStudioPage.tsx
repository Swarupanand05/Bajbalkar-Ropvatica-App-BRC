import React, { useState } from 'react';
import { Megaphone, Send, Users, CheckCircle2, Sparkles, Filter } from 'lucide-react';
import { api } from '../services/api.service';

export const BroadcastStudioPage: React.FC = () => {
  const [name, setName] = useState('Early Blight Fungal Advisory Bulletin');
  const [text, setText] = useState(
    '📢 [AGRONOMY ALERT] High relative humidity (>85%) and cloudy skies favor Early Blight in Tomato. Apply preventative spray of Azoxystrobin 18.2% + Difenoconazole 11.4% SC @ 1ml/L in early morning.'
  );
  const [selectedCrop, setSelectedCrop] = useState('Tomato');
  const [selectedDistrict, setSelectedDistrict] = useState('Pune');
  const [loading, setLoading] = useState(false);
  const [successMessage, setSuccessMessage] = useState<string | null>(null);

  const handleLaunchCampaign = async (e: React.FormEvent) => {
    e.preventDefault();
    setLoading(true);
    setSuccessMessage(null);
    try {
      const created = await api.createCampaign({
        name,
        contentType: 0,
        text,
        audience: {
          type: 'filter',
          crops: [selectedCrop],
          districts: [selectedDistrict],
        },
        schedule: { type: 'immediate' },
        batchSize: 500,
      });

      if (created.id) {
        await api.launchCampaign(created.id);
        setSuccessMessage(`Campaign "${name}" launched successfully! Background push delivery is active.`);
      }
    } catch (err: any) {
      alert(`Campaign launch failed: ${err.message}`);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div style={{ maxWidth: '840px' }}>
      <div className="glass-panel" style={{ padding: '28px' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: '10px', marginBottom: '6px' }}>
          <Megaphone size={22} color="var(--emerald-500)" />
          <h3 style={{ fontSize: '18px', fontWeight: 700 }}>Targeted Farmer Advisory Campaign Studio</h3>
        </div>
        <p style={{ fontSize: '13px', color: 'var(--text-secondary)', marginBottom: '24px' }}>
          Broadcast mass pest alerts, weather advisories, and spraying schedules targeted to specific crop varieties and districts.
        </p>

        {successMessage && (
          <div style={{ padding: '14px 18px', background: 'rgba(16, 185, 129, 0.15)', border: '1px solid rgba(16, 185, 129, 0.3)', borderRadius: 'var(--radius-md)', display: 'flex', alignItems: 'center', gap: '10px', marginBottom: '20px' }}>
            <CheckCircle2 size={18} color="var(--emerald-500)" />
            <span style={{ fontSize: '13px', color: '#a7f3d0', fontWeight: 600 }}>{successMessage}</span>
          </div>
        )}

        <form onSubmit={handleLaunchCampaign} style={{ display: 'flex', flexDirection: 'column', gap: '20px' }}>
          {/* Campaign Name */}
          <div>
            <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
              Campaign Title *
            </label>
            <input
              type="text"
              className="input-field"
              value={name}
              onChange={(e) => setName(e.target.value)}
              required
            />
          </div>

          {/* Audience Filter Grid */}
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '16px' }}>
            <div>
              <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
                Target Crop
              </label>
              <select
                className="input-field"
                value={selectedCrop}
                onChange={(e) => setSelectedCrop(e.target.value)}
              >
                <option value="Tomato">Tomato (टोमॅटो)</option>
                <option value="Onion">Onion (कांदा)</option>
                <option value="Grapes">Grapes (द्राक्षे)</option>
                <option value="Cotton">Cotton (कापूस)</option>
                <option value="Soybean">Soybean (सोयाबीन)</option>
              </select>
            </div>

            <div>
              <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
                Target District
              </label>
              <select
                className="input-field"
                value={selectedDistrict}
                onChange={(e) => setSelectedDistrict(e.target.value)}
              >
                <option value="Pune">Pune (Junnar / Ambegaon)</option>
                <option value="Nashik">Nashik (Niphad / Dindori)</option>
                <option value="Ahmednagar">Ahmednagar (Sangamner)</option>
                <option value="Solapur">Solapur</option>
                <option value="Kolhapur">Kolhapur</option>
              </select>
            </div>
          </div>

          {/* Message Content */}
          <div>
            <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
              Advisory Message Body (Trilingual Push Notification) *
            </label>
            <textarea
              className="input-field"
              rows={4}
              value={text}
              onChange={(e) => setText(e.target.value)}
              required
            />
          </div>

          {/* Targeted Reach Estimator */}
          <div style={{ padding: '14px 18px', background: '#1e293b', borderRadius: 'var(--radius-md)', display: 'flex', alignItems: 'center', justifyContent: 'space-between', border: '1px solid var(--border)' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
              <Users size={18} color="var(--emerald-500)" />
              <span style={{ fontSize: '13px', color: 'var(--text-primary)', fontWeight: 600 }}>
                Estimated Audience: ~1,240 Registered {selectedCrop} Farmers in {selectedDistrict}
              </span>
            </div>
            <span className="badge badge-emerald">Hangfire Batch Queue</span>
          </div>

          {/* Submit */}
          <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: '8px' }}>
            <button type="submit" className="btn btn-primary" disabled={loading}>
              <Send size={16} />
              {loading ? 'Broadcasting...' : 'Launch Instant Advisory Campaign'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
