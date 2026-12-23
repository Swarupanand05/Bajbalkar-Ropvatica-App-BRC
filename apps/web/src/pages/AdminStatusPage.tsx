import React, { useState, useEffect } from 'react';
import {
  ShieldCheck,
  Users,
  Clock,
  CheckCircle2,
  XCircle,
  AlertCircle,
  RefreshCw,
  TrendingUp,
  Activity,
  Zap,
} from 'lucide-react';

import { api } from '../services/api.service';

// ── Types ──────────────────────────────────────────────────────────
interface CaseStatusSummary {
  open: number;
  assigned: number;
  inProgress: number;
  resolved: number;
  closed: number;
  total: number;
  generatedAt: string;
}

interface FarmerCount {
  totalUsers: number;
  farmers: number;
  consultants: number;
  admins: number;
  scaleCapacity: string;
}

const DEFAULT_SUMMARY: CaseStatusSummary = {
  open: 0,
  assigned: 0,
  inProgress: 0,
  resolved: 0,
  closed: 0,
  total: 0,
  generatedAt: new Date().toISOString(),
};

const DEFAULT_FARMERS: FarmerCount = {
  totalUsers: 0,
  farmers: 0,
  consultants: 0,
  admins: 0,
  scaleCapacity: '50,000 – 70,000',
};

// ── Status card config ─────────────────────────────────────────────
const STATUS_CONFIGS = [
  {
    key: 'open' as const,
    label: 'Open / Pending',
    sublabel: 'Awaiting triage',
    icon: AlertCircle,
    gradient: 'linear-gradient(135deg, rgba(239,68,68,0.18), rgba(220,38,38,0.08))',
    border: 'rgba(239,68,68,0.35)',
    iconColor: '#ef4444',
    iconBg: 'rgba(239,68,68,0.15)',
    badgeClass: 'badge-red',
    dot: '#ef4444',
  },
  {
    key: 'assigned' as const,
    label: 'Assigned',
    sublabel: 'Consultant assigned',
    icon: Users,
    gradient: 'linear-gradient(135deg, rgba(245,158,11,0.18), rgba(217,119,6,0.08))',
    border: 'rgba(245,158,11,0.35)',
    iconColor: '#f59e0b',
    iconBg: 'rgba(245,158,11,0.15)',
    badgeClass: 'badge-gold',
    dot: '#f59e0b',
  },
  {
    key: 'inProgress' as const,
    label: 'In Progress',
    sublabel: 'Diagnosis active',
    icon: Activity,
    gradient: 'linear-gradient(135deg, rgba(59,130,246,0.18), rgba(37,99,235,0.08))',
    border: 'rgba(59,130,246,0.35)',
    iconColor: '#3b82f6',
    iconBg: 'rgba(59,130,246,0.15)',
    badgeClass: 'badge-blue',
    dot: '#3b82f6',
  },
  {
    key: 'resolved' as const,
    label: 'Resolved',
    sublabel: 'Prescription issued',
    icon: CheckCircle2,
    gradient: 'linear-gradient(135deg, rgba(16,185,129,0.18), rgba(5,150,105,0.08))',
    border: 'rgba(16,185,129,0.35)',
    iconColor: '#10b981',
    iconBg: 'rgba(16,185,129,0.15)',
    badgeClass: 'badge-emerald',
    dot: '#10b981',
  },
  {
    key: 'closed' as const,
    label: 'Closed',
    sublabel: 'Farmer confirmed',
    icon: XCircle,
    gradient: 'linear-gradient(135deg, rgba(100,116,139,0.18), rgba(71,85,105,0.08))',
    border: 'rgba(100,116,139,0.25)',
    iconColor: '#94a3b8',
    iconBg: 'rgba(100,116,139,0.15)',
    badgeClass: '',
    dot: '#64748b',
  },
];

// ── Animated number component ──────────────────────────────────────
const AnimatedCount: React.FC<{ value: number; duration?: number }> = ({
  value,
  duration = 1200,
}) => {
  const [display, setDisplay] = useState(0);

  useEffect(() => {
    let start = 0;
    const step = value / (duration / 16);
    const timer = setInterval(() => {
      start += step;
      if (start >= value) {
        setDisplay(value);
        clearInterval(timer);
      } else {
        setDisplay(Math.floor(start));
      }
    }, 16);
    return () => clearInterval(timer);
  }, [value, duration]);

  return <span>{display.toLocaleString('en-IN')}</span>;
};

// ── Donut ring for funnel visualisation ───────────────────────────
const DonutRing: React.FC<{ summary: CaseStatusSummary }> = ({ summary }) => {
  const segments = [
    { value: summary.open, color: '#ef4444', label: 'Open' },
    { value: summary.assigned, color: '#f59e0b', label: 'Assigned' },
    { value: summary.inProgress, color: '#3b82f6', label: 'In Progress' },
    { value: summary.resolved, color: '#10b981', label: 'Resolved' },
    { value: summary.closed, color: '#475569', label: 'Closed' },
  ];

  const total = summary.total || 1;
  let cumulative = 0;
  const r = 70;
  const cx = 90;
  const cy = 90;
  const circumference = 2 * Math.PI * r;

  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: '28px' }}>
      <svg width="180" height="180" viewBox="0 0 180 180">
        {segments.map((seg, i) => {
          const ratio = seg.value / total;
          const offset = circumference - ratio * circumference;
          const rotation = (cumulative / total) * 360 - 90;
          cumulative += seg.value;
          return (
            <circle
              key={i}
              cx={cx}
              cy={cy}
              r={r}
              fill="none"
              stroke={seg.color}
              strokeWidth="18"
              strokeDasharray={`${ratio * circumference} ${circumference}`}
              strokeDashoffset={0}
              transform={`rotate(${rotation} ${cx} ${cy})`}
              style={{ transition: 'all 0.6s ease', opacity: 0.9 }}
            />
          );
        })}
        <circle cx={cx} cy={cy} r="52" fill="#0f172a" />
        <text x={cx} y={cy - 8} textAnchor="middle" fill="#f1f5f9" fontSize="20" fontWeight="800">
          {total.toLocaleString('en-IN')}
        </text>
        <text x={cx} y={cy + 12} textAnchor="middle" fill="#64748b" fontSize="10" fontWeight="500">
          TOTAL CASES
        </text>
      </svg>

      <div style={{ display: 'flex', flexDirection: 'column', gap: '10px' }}>
        {segments.map((seg, i) => (
          <div key={i} style={{ display: 'flex', alignItems: 'center', gap: '10px', fontSize: '13px' }}>
            <div style={{ width: '10px', height: '10px', borderRadius: '50%', background: seg.color, flexShrink: 0 }} />
            <span style={{ color: 'var(--text-secondary)', minWidth: '80px' }}>{seg.label}</span>
            <span style={{ fontWeight: 700, color: 'var(--text-primary)' }}>
              {seg.value.toLocaleString('en-IN')}
            </span>
            <span style={{ color: 'var(--text-muted)', fontSize: '11px' }}>
              ({Math.round((seg.value / total) * 100)}%)
            </span>
          </div>
        ))}
      </div>
    </div>
  );
};

// ── Main Admin Status Page ─────────────────────────────────────────
export const AdminStatusPage: React.FC = () => {
  const [summary, setSummary] = useState<CaseStatusSummary>(DEFAULT_SUMMARY);
  const [farmers, setFarmers] = useState<FarmerCount>(DEFAULT_FARMERS);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [lastRefresh, setLastRefresh] = useState(new Date());

  const fetchLiveStats = async () => {
    setIsRefreshing(true);
    try {
      const [summaryRes, farmerRes] = await Promise.allSettled([
        api.getCaseStatusSummary(),
        api.getFarmerCount(),
      ]);

      if (summaryRes.status === 'fulfilled' && summaryRes.value) {
        setSummary(summaryRes.value);
      }
      if (farmerRes.status === 'fulfilled' && farmerRes.value) {
        setFarmers(farmerRes.value);
      }
      setLastRefresh(new Date());
    } catch (_) {
      // keep current state
    } finally {
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchLiveStats();
  }, []);

  const handleRefresh = async () => {
    await fetchLiveStats();
  };

  const resolutionRate = summary.total > 0
    ? Math.round(((summary.resolved + summary.closed) / summary.total) * 100)
    : 0;

  return (
    <div>
      {/* ── Hero Banner ─────────────────────────────────────────── */}
      <div style={{
        padding: '24px 32px',
        background: 'linear-gradient(135deg, rgba(59,130,246,0.15), rgba(30,64,175,0.35))',
        border: '1px solid rgba(59,130,246,0.3)',
        borderRadius: 'var(--radius-lg)',
        marginBottom: '28px',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        flexWrap: 'wrap',
        gap: '16px',
      }}>
        <div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
            <ShieldCheck size={22} color="#60a5fa" />
            <span className="badge" style={{ background: 'rgba(59,130,246,0.2)', color: '#60a5fa', border: '1px solid rgba(59,130,246,0.4)' }}>
              Admin View · Restricted Access
            </span>
            <span style={{ fontSize: '12px', color: '#93c5fd' }}>
              Scale Capacity: {farmers.scaleCapacity} Farmers
            </span>
          </div>
          <h2 style={{ fontSize: '22px', fontWeight: 800, color: '#ffffff', marginTop: '8px' }}>
            Case Status Overview Dashboard
          </h2>
          <p style={{ fontSize: '13.5px', color: '#bfdbfe', marginTop: '4px' }}>
            Live aggregation of all advisory cases across the Ropvatika network. Refreshes on demand.
          </p>
        </div>

        <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-end', gap: '8px' }}>
          <button
            className="btn btn-secondary"
            onClick={handleRefresh}
            disabled={isRefreshing}
            style={{ display: 'flex', alignItems: 'center', gap: '8px' }}
          >
            <RefreshCw size={15} style={{ animation: isRefreshing ? 'spin 0.8s linear infinite' : 'none' }} />
            {isRefreshing ? 'Refreshing…' : 'Refresh Now'}
          </button>
          <span style={{ fontSize: '11px', color: '#64748b' }}>
            Last updated: {lastRefresh.toLocaleTimeString('en-IN')}
          </span>
        </div>
      </div>

      {/* ── Farmer Scale KPI Row ────────────────────────────────── */}
      <div style={{
        display: 'grid',
        gridTemplateColumns: 'repeat(4, 1fr)',
        gap: '16px',
        marginBottom: '28px',
      }}>
        {[
          { label: 'Registered Farmers', value: farmers.farmers, icon: Users, color: '#10b981', bg: 'rgba(16,185,129,0.15)', target: '50K–70K Capacity' },
          { label: 'Active Consultants', value: farmers.consultants, icon: ShieldCheck, color: '#3b82f6', bg: 'rgba(59,130,246,0.15)', target: 'Advisory Network' },
          { label: 'Resolution Rate', value: resolutionRate, icon: TrendingUp, color: '#a78bfa', bg: 'rgba(139,92,246,0.15)', suffix: '%', target: 'Cases Closed/Resolved' },
          { label: 'Total Cases Filed', value: summary.total, icon: Zap, color: '#f59e0b', bg: 'rgba(245,158,11,0.15)', target: 'All time' },
        ].map((kpi, idx) => (
          <div
            key={idx}
            className="glass-panel"
            style={{ padding: '20px', position: 'relative', overflow: 'hidden' }}
          >
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
              <div>
                <div style={{ fontSize: '12px', color: 'var(--text-muted)', fontWeight: 500, marginBottom: '8px' }}>
                  {kpi.label}
                </div>
                <div style={{ fontSize: '28px', fontWeight: 800, color: 'var(--text-primary)', lineHeight: 1 }}>
                  <AnimatedCount value={kpi.value} />{kpi.suffix ?? ''}
                </div>
                <div style={{ fontSize: '11px', color: kpi.color, marginTop: '6px', fontWeight: 500 }}>
                  {kpi.target}
                </div>
              </div>
              <div style={{ padding: '10px', borderRadius: 'var(--radius-md)', background: kpi.bg }}>
                <kpi.icon size={20} color={kpi.color} />
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* ── Case Status Cards Grid ──────────────────────────────── */}
      <div style={{
        display: 'grid',
        gridTemplateColumns: 'repeat(5, 1fr)',
        gap: '16px',
        marginBottom: '28px',
      }}>
        {STATUS_CONFIGS.map((cfg) => {
          const value = summary[cfg.key];
          const pct = summary.total > 0 ? Math.round((value / summary.total) * 100) : 0;
          return (
            <div
              key={cfg.key}
              style={{
                padding: '22px 20px',
                background: cfg.gradient,
                border: `1px solid ${cfg.border}`,
                borderRadius: 'var(--radius-lg)',
                display: 'flex',
                flexDirection: 'column',
                gap: '14px',
                position: 'relative',
                overflow: 'hidden',
                transition: 'transform 0.2s ease, box-shadow 0.2s ease',
                cursor: 'default',
              }}
              onMouseEnter={(e) => {
                (e.currentTarget as HTMLDivElement).style.transform = 'translateY(-3px)';
                (e.currentTarget as HTMLDivElement).style.boxShadow = `0 8px 24px ${cfg.border}`;
              }}
              onMouseLeave={(e) => {
                (e.currentTarget as HTMLDivElement).style.transform = 'translateY(0)';
                (e.currentTarget as HTMLDivElement).style.boxShadow = 'none';
              }}
            >
              {/* Icon + label */}
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                  <div style={{ padding: '8px', borderRadius: 'var(--radius-md)', background: cfg.iconBg }}>
                    <cfg.icon size={16} color={cfg.iconColor} />
                  </div>
                  <span style={{ fontSize: '12px', fontWeight: 600, color: cfg.iconColor }}>
                    {cfg.label}
                  </span>
                </div>
                <div style={{
                  width: '8px', height: '8px', borderRadius: '50%',
                  background: cfg.dot,
                  boxShadow: `0 0 6px ${cfg.dot}`,
                  animation: cfg.key === 'open' ? 'pulse 2s ease-in-out infinite' : 'none',
                }} />
              </div>

              {/* Count */}
              <div style={{ fontSize: '36px', fontWeight: 900, color: 'var(--text-primary)', lineHeight: 1 }}>
                <AnimatedCount value={value} />
              </div>

              {/* Sublabel + percentage */}
              <div>
                <div style={{ fontSize: '11px', color: 'var(--text-muted)', marginBottom: '6px' }}>
                  {cfg.sublabel}
                </div>
                <div style={{ height: '4px', background: 'rgba(255,255,255,0.08)', borderRadius: 'var(--radius-full)', overflow: 'hidden' }}>
                  <div style={{
                    height: '100%',
                    width: `${pct}%`,
                    background: cfg.dot,
                    borderRadius: 'var(--radius-full)',
                    transition: 'width 1.2s ease',
                  }} />
                </div>
                <div style={{ fontSize: '11px', color: 'var(--text-muted)', marginTop: '4px', textAlign: 'right' }}>
                  {pct}% of total
                </div>
              </div>
            </div>
          );
        })}
      </div>

      {/* ── Bottom Row: Donut Chart + Conversion Funnel ─────────── */}
      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1.2fr', gap: '24px' }}>

        {/* Donut ring */}
        <div className="glass-panel" style={{ padding: '28px' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '24px' }}>
            <Activity size={18} color="var(--accent-blue)" />
            <h3 style={{ fontSize: '16px', fontWeight: 700 }}>Case Distribution</h3>
          </div>
          <DonutRing summary={summary} />
        </div>

        {/* Conversion funnel */}
        <div className="glass-panel" style={{ padding: '28px' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '24px' }}>
            <TrendingUp size={18} color="var(--emerald-500)" />
            <h3 style={{ fontSize: '16px', fontWeight: 700 }}>Advisory Case Funnel</h3>
          </div>

          <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
            {STATUS_CONFIGS.map((cfg, i) => {
              const value = summary[cfg.key];
              const pct = summary.total > 0 ? Math.round((value / summary.total) * 100) : 0;
              const barWidth = Math.max(pct, 2);
              return (
                <div key={i}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '13px', marginBottom: '6px' }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                      <div style={{ width: '8px', height: '8px', borderRadius: '50%', background: cfg.dot }} />
                      <span style={{ fontWeight: 600 }}>{cfg.label}</span>
                    </div>
                    <span style={{ color: 'var(--text-secondary)' }}>
                      {value.toLocaleString('en-IN')} cases ({pct}%)
                    </span>
                  </div>
                  <div style={{ height: '8px', background: '#1e293b', borderRadius: 'var(--radius-full)', overflow: 'hidden' }}>
                    <div style={{
                      height: '100%',
                      width: `${barWidth}%`,
                      background: `linear-gradient(90deg, ${cfg.dot}, ${cfg.dot}99)`,
                      borderRadius: 'var(--radius-full)',
                      transition: 'width 1.2s ease',
                    }} />
                  </div>
                </div>
              );
            })}
          </div>

          {/* Summary callout */}
          <div style={{
            marginTop: '20px',
            padding: '14px 16px',
            background: 'rgba(16,185,129,0.08)',
            border: '1px solid rgba(16,185,129,0.25)',
            borderRadius: 'var(--radius-md)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
          }}>
            <div style={{ fontSize: '13px', fontWeight: 700, color: '#10b981' }}>
              Overall Resolution Rate
            </div>
            <div style={{ fontSize: '24px', fontWeight: 900, color: '#10b981' }}>
              {resolutionRate}%
            </div>
          </div>
        </div>
      </div>

      <style>{`
        @keyframes spin { to { transform: rotate(360deg); } }
        @keyframes pulse {
          0%, 100% { opacity: 1; transform: scale(1); }
          50% { opacity: 0.5; transform: scale(0.8); }
        }
        .badge-blue {
          background: rgba(59,130,246,0.15);
          color: #60a5fa;
          border: 1px solid rgba(59,130,246,0.3);
        }
      `}</style>
    </div>
  );
};
