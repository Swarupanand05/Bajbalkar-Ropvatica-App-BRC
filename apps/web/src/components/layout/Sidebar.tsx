import React from 'react';
import {
  LayoutDashboard,
  Stethoscope,
  Users,
  Megaphone,
  Radio,
  PhoneCall,
  Bot,
  BarChart3,
  LogOut,
  Sprout,
  ShieldCheck,
  Sparkles,
  BookOpen,
  LucideIcon
} from 'lucide-react';

export type NavItem =
  | 'dashboard'
  | 'kalidas-inbox'
  | 'ai-knowledge'
  | 'crop-catalog'
  | 'advisory'
  | 'crm'
  | 'bot'
  | 'campaigns'
  | 'channels'
  | 'calls'
  | 'analytics'
  | 'admin';

interface SidebarProps {
  currentTab: NavItem;
  onSelectTab: (tab: NavItem) => void;
  onLogout: () => void;
  /** The current user's role. Used to show/hide Admin-only nav items. */
  userRole?: string;
}

export const Sidebar: React.FC<SidebarProps> = ({
  currentTab,
  onSelectTab,
  onLogout,
  userRole,
}) => {
  const isAdmin =
    userRole === 'Admin' || userRole === 'BRCAdmin' || userRole === 'SuperAdmin';

  const navItems: { id: NavItem; label: string; icon: LucideIcon }[] = [
    { id: 'dashboard', label: 'Overview', icon: LayoutDashboard },
    { id: 'kalidas-inbox', label: 'Kalidas Assistance (Act-As)', icon: Sparkles },
    { id: 'ai-knowledge', label: 'AI Knowledge Base', icon: BookOpen },
    { id: 'crop-catalog', label: 'Master Crop Catalog', icon: Sprout },
    { id: 'advisory', label: 'Advisory Triage Desk', icon: Stethoscope },
    { id: 'crm', label: 'Farmer Directory & CRM', icon: Users },
    { id: 'bot', label: 'WhatsApp Bot Studio', icon: Bot },
    { id: 'campaigns', label: 'Advisory Campaigns', icon: Megaphone },
    { id: 'channels', label: 'Broadcast Channels', icon: Radio },
    { id: 'calls', label: 'Tele-Consultation', icon: PhoneCall },
    { id: 'analytics', label: 'Disease Analytics', icon: BarChart3 },
  ];

  return (
    <aside className="sidebar">
      {/* Brand Header */}
      <div style={{ padding: '20px 16px', borderBottom: '1px solid var(--border)', display: 'flex', alignItems: 'center', gap: '12px' }}>
        <img
          src="/app_logo.png"
          alt="बजबळकर रोपवाटिका"
          style={{
            width: '44px',
            height: '44px',
            borderRadius: '50%',
            objectFit: 'cover',
            boxShadow: '0 4px 12px rgba(0, 0, 0, 0.25)',
            border: '2px solid #f59e0b',
          }}
        />
        <div style={{ minWidth: 0, flex: 1 }}>
          <h2 style={{ fontSize: '14px', fontWeight: 800, color: '#f8fafc', letterSpacing: '-0.2px', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
            बजबळकर रोपवाटिका
          </h2>
          <span style={{ fontSize: '11px', color: '#f59e0b', fontWeight: 700, letterSpacing: '0.4px', display: 'block' }}>
            & कन्सल्टन्सी · Agronomist Desk
          </span>
        </div>
      </div>

      {/* Navigation List */}
      <nav style={{ flex: 1, padding: '20px 12px', display: 'flex', flexDirection: 'column', gap: '4px' }}>
        {navItems.map((item) => {
          const Icon = item.icon;
          const isActive = currentTab === item.id;
          return (
            <button
              key={item.id}
              onClick={() => onSelectTab(item.id)}
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: '12px',
                padding: '12px 16px',
                borderRadius: 'var(--radius-md)',
                fontSize: '13.5px',
                fontWeight: isActive ? 600 : 500,
                color: isActive ? '#ffffff' : 'var(--text-secondary)',
                background: isActive ? 'linear-gradient(90deg, rgba(16, 185, 129, 0.2), rgba(16, 185, 129, 0.05))' : 'transparent',
                border: 'none',
                borderLeft: isActive ? '3px solid var(--emerald-500)' : '3px solid transparent',
                cursor: 'pointer',
                textAlign: 'left',
                transition: 'all 0.15s ease',
              }}
            >
              <Icon size={18} className={isActive ? 'text-emerald-400' : 'text-slate-400'} />
              <span>{item.label}</span>
            </button>
          );
        })}

        {/* Admin-only section — visible only to Admin / SuperAdmin */}
        {isAdmin && (
          <>
            <div style={{
              margin: '12px 4px 8px',
              borderTop: '1px solid var(--border)',
              paddingTop: '12px',
            }}>
              <span style={{ fontSize: '10px', color: 'var(--text-muted)', fontWeight: 700, textTransform: 'uppercase', letterSpacing: '1px', paddingLeft: '16px' }}>
                Admin
              </span>
            </div>
            <button
              onClick={() => onSelectTab('admin')}
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: '12px',
                padding: '12px 16px',
                borderRadius: 'var(--radius-md)',
                fontSize: '13.5px',
                fontWeight: currentTab === 'admin' ? 600 : 500,
                color: currentTab === 'admin' ? '#ffffff' : '#93c5fd',
                background: currentTab === 'admin'
                  ? 'linear-gradient(90deg, rgba(59,130,246,0.22), rgba(59,130,246,0.06))'
                  : 'transparent',
                border: 'none',
                borderLeft: currentTab === 'admin' ? '3px solid #3b82f6' : '3px solid transparent',
                cursor: 'pointer',
                textAlign: 'left',
                transition: 'all 0.15s ease',
                width: '100%',
              }}
            >
              <ShieldCheck size={18} color={currentTab === 'admin' ? '#60a5fa' : '#64748b'} />
              <span>Case Status Overview</span>
            </button>
          </>
        )}
      </nav>

      {/* Footer User Info */}
      <div style={{ padding: '16px 20px', borderTop: '1px solid var(--border)', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
          <div style={{ width: '34px', height: '34px', borderRadius: '50%', background: '#334155', display: 'flex', alignItems: 'center', justifyContent: 'center', fontWeight: 700, fontSize: '13px' }}>
            AG
          </div>
          <div>
            <div style={{ fontSize: '13px', fontWeight: 600 }}>Chief Agronomist</div>
            <div style={{ fontSize: '11px', color: 'var(--text-muted)' }}>Maharashtra Zone</div>
          </div>
        </div>
        <button
          onClick={onLogout}
          style={{ background: 'transparent', border: 'none', color: 'var(--text-secondary)', cursor: 'pointer', padding: '6px' }}
          title="Sign Out"
        >
          <LogOut size={18} />
        </button>
      </div>
    </aside>
  );
};
