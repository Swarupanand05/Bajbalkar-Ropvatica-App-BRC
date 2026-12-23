import React from 'react';
import { Bell, Search, ShieldCheck, Wifi } from 'lucide-react';

interface HeaderProps {
  title: string;
  subtitle?: string;
}

export const Header: React.FC<HeaderProps> = ({ title, subtitle }) => {
  return (
    <header className="top-header">
      <div>
        <h1 style={{ fontSize: '20px', fontWeight: 700, color: 'var(--text-primary)' }}>{title}</h1>
        {subtitle && <p style={{ fontSize: '12px', color: 'var(--text-secondary)' }}>{subtitle}</p>}
      </div>

      <div style={{ display: 'flex', alignItems: 'center', gap: '16px' }}>
        {/* Search Bar */}
        <div style={{ position: 'relative', width: '280px' }}>
          <Search size={16} color="var(--text-secondary)" style={{ position: 'absolute', left: '12px', top: '12px' }} />
          <input
            type="text"
            placeholder="Search farmer ID, ticket, crop..."
            className="input-field"
            style={{ paddingLeft: '36px', height: '40px' }}
          />
        </div>

        {/* Live System Indicators */}
        <div style={{ display: 'flex', alignItems: 'center', gap: '8px', padding: '6px 12px', background: 'rgba(16, 185, 129, 0.1)', borderRadius: 'var(--radius-md)', border: '1px solid rgba(16, 185, 129, 0.2)' }}>
          <Wifi size={14} color="var(--emerald-500)" />
          <span style={{ fontSize: '12px', color: 'var(--emerald-500)', fontWeight: 600 }}>SignalR Active</span>
        </div>

        <div style={{ display: 'flex', alignItems: 'center', gap: '8px', padding: '6px 12px', background: 'rgba(59, 130, 246, 0.1)', borderRadius: 'var(--radius-md)', border: '1px solid rgba(59, 130, 246, 0.2)' }}>
          <ShieldCheck size={14} color="var(--accent-blue)" />
          <span style={{ fontSize: '12px', color: 'var(--accent-blue)', fontWeight: 600 }}>HITL AI Guard</span>
        </div>

        <button className="btn btn-secondary" style={{ padding: '10px' }}>
          <Bell size={18} />
        </button>
      </div>
    </header>
  );
};
