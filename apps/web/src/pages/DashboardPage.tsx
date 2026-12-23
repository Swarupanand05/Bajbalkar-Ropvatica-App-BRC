import React, { useState, useEffect } from 'react';
import {
  Stethoscope,
  Users,
  CheckCircle2,
  AlertOctagon,
  TrendingUp,
  ArrowRight,
  Sparkles,
  PhoneCall
} from 'lucide-react';
import { StatCard } from '../components/common/StatCard';
import { AdvisoryTicket } from '../types/advisory.types';
import { api } from '../services/api.service';

interface DashboardPageProps {
  tickets: AdvisoryTicket[];
  isAdmin?: boolean;
  onOpenAdvisoryDesk: () => void;
  onOpenCallingDesk: () => void;
}

export const DashboardPage: React.FC<DashboardPageProps> = ({
  tickets,
  isAdmin = false,
  onOpenAdvisoryDesk,
  onOpenCallingDesk,
}) => {
  const [liveSummary, setLiveSummary] = useState<any>(null);
  const [farmerMetrics, setFarmerMetrics] = useState<any>(null);

  useEffect(() => {
    if (!isAdmin) return;
    let active = true;
    (async () => {
      try {
        const [summary, count] = await Promise.all([
          api.getCaseStatusSummary().catch(() => null),
          api.getFarmerCount().catch(() => null),
        ]);
        if (active) {
          setLiveSummary(summary);
          setFarmerMetrics(count);
        }
      } catch {
        // Keep derived live ticket counts cleanly without synthetic stats
      }
    })();
    return () => {
      active = false;
    };
  }, [isAdmin]);

  const pendingTickets = tickets.filter((t) => t.status === 'Open' || t.status === 'Assigned');
  const resolvedTickets = tickets.filter((t) => t.status === 'Resolved' || t.status === 'Closed');

  // Compute disease distribution dynamically from live advisory tickets
  const cropBreakdown = Object.entries(
    tickets.reduce<Record<string, number>>((acc, t) => {
      const label = t.aiSuggestion?.suggestedDisease || t.cropName || 'Uncategorized';
      acc[label] = (acc[label] ?? 0) + 1;
      return acc;
    }, {})
  )
    .sort((a, b) => b[1] - a[1])
    .slice(0, 4);

  const totalCasesForRadar = Math.max(1, tickets.length);

  return (
    <div>
      {/* Top Banner */}
      <div style={{
        padding: '24px 32px',
        background: 'linear-gradient(135deg, rgba(16, 185, 129, 0.15), rgba(6, 78, 59, 0.4))',
        border: '1px solid rgba(16, 185, 129, 0.3)',
        borderRadius: 'var(--radius-lg)',
        marginBottom: '28px',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between'
      }}>
        <div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
            <span className="badge badge-emerald">Live Telemetry</span>
            <span style={{ fontSize: '12px', color: '#a7f3d0' }}>Kisan Agronomist Network</span>
          </div>
          <h2 style={{ fontSize: '22px', fontWeight: 800, color: '#ffffff', marginTop: '6px' }}>
            Maharashtra Kharif & Rabi Crop Advisory Console
          </h2>
          <p style={{ fontSize: '13.5px', color: '#d1fae5', marginTop: '4px' }}>
            Human-in-the-Loop crop health triage desk with verified agronomist sign-off.
          </p>
        </div>

        <div style={{ display: 'flex', gap: '12px' }}>
          <button className="btn btn-primary" onClick={onOpenAdvisoryDesk}>
            <Stethoscope size={16} />
            Review Pending Tickets ({liveSummary?.open ?? pendingTickets.length})
          </button>
          <button className="btn btn-secondary" onClick={onOpenCallingDesk}>
            <PhoneCall size={16} />
            Tele-Consultation
          </button>
        </div>
      </div>

      {/* KPI Stats Grid (Strictly Live Counts) */}
      <div className="grid-stats">
        <StatCard
          label="Active Advisory Cases"
          value={liveSummary?.open ?? pendingTickets.length}
          change="Live"
          isPositive={false}
          icon={AlertOctagon}
          iconBg="rgba(245, 158, 11, 0.15)"
          iconColor="#f59e0b"
        />
        <StatCard
          label="Prescriptions Issued"
          value={liveSummary ? (liveSummary.resolved ?? 0) + (liveSummary.closed ?? 0) : resolvedTickets.length}
          change="Verified"
          isPositive={true}
          icon={CheckCircle2}
          iconBg="rgba(16, 185, 129, 0.15)"
          iconColor="#10b981"
        />
        <StatCard
          label="Registered Farmers"
          value={farmerMetrics?.farmers ?? '—'}
          change={farmerMetrics?.scaleCapacity ?? 'Database'}
          isPositive={true}
          icon={Users}
          iconBg="rgba(59, 130, 246, 0.15)"
          iconColor="#3b82f6"
        />
        <StatCard
          label="Total Tracked Cases"
          value={liveSummary?.total ?? tickets.length}
          change="Queue"
          isPositive={true}
          icon={TrendingUp}
          iconBg="rgba(139, 92, 246, 0.15)"
          iconColor="#8b5cf6"
        />
      </div>

      {/* Two Column Layout: Urgent Triage + Live Case Radar */}
      <div style={{ display: 'grid', gridTemplateColumns: '1.6fr 1fr', gap: '24px' }}>
        <div className="glass-panel" style={{ padding: '24px' }}>
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '18px' }}>
            <h3 style={{ fontSize: '16px', fontWeight: 700 }}>Priority Incoming Cases</h3>
            <button
              onClick={onOpenAdvisoryDesk}
              style={{ background: 'transparent', border: 'none', color: 'var(--emerald-500)', fontSize: '13px', fontWeight: 600, cursor: 'pointer', display: 'flex', alignItems: 'center', gap: '4px' }}
            >
              View all <ArrowRight size={14} />
            </button>
          </div>

          {tickets.length === 0 ? (
            <div style={{ padding: '24px', textAlign: 'center', color: 'var(--text-secondary)', fontSize: '13.5px' }}>
              No active incoming cases in queue.
            </div>
          ) : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
              {tickets.slice(0, 4).map((ticket) => (
                <div
                  key={ticket.id}
                  style={{
                    padding: '16px',
                    background: 'rgba(30, 41, 59, 0.6)',
                    border: '1px solid var(--border)',
                    borderRadius: 'var(--radius-md)',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    gap: '16px'
                  }}
                >
                  <div>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                      <span className="badge badge-gold">{ticket.ticketNumber}</span>
                      <span style={{ fontSize: '13.5px', fontWeight: 700, color: 'var(--text-primary)' }}>
                        {ticket.cropName} ({ticket.cropVariety || 'Standard'})
                      </span>
                      <span className={`badge ${ticket.severity === 'Critical' ? 'badge-red' : 'badge-emerald'}`}>
                        {ticket.severity}
                      </span>
                    </div>
                    <div style={{ fontSize: '13px', color: 'var(--text-secondary)', marginTop: '4px' }}>
                      {ticket.title}
                    </div>
                  </div>

                  <button
                    className="btn btn-primary"
                    style={{ padding: '8px 14px', fontSize: '12px' }}
                    onClick={onOpenAdvisoryDesk}
                  >
                    Diagnose
                  </button>
                </div>
              ))}
            </div>
          )}
        </div>

        {/* Live Ticket Distribution Radar */}
        <div className="glass-panel" style={{ padding: '24px' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '18px' }}>
            <Sparkles size={18} color="var(--emerald-500)" />
            <h3 style={{ fontSize: '16px', fontWeight: 700 }}>Active Case Radar</h3>
          </div>

          {cropBreakdown.length === 0 ? (
            <div style={{ fontSize: '13px', color: 'var(--text-secondary)' }}>
              Awaiting live ticket data to compute distribution.
            </div>
          ) : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
              {cropBreakdown.map(([label, count], idx) => {
                const percentage = Math.round((count / totalCasesForRadar) * 100);
                return (
                  <div key={idx}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '13px', fontWeight: 600, marginBottom: '6px' }}>
                      <span>{label}</span>
                      <span style={{ color: 'var(--text-secondary)' }}>{count} cases</span>
                    </div>
                    <div style={{ height: '6px', background: '#1e293b', borderRadius: 'var(--radius-full)', overflow: 'hidden' }}>
                      <div style={{ height: '100%', width: `${percentage}%`, background: 'var(--emerald-500)', borderRadius: 'var(--radius-full)' }} />
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
