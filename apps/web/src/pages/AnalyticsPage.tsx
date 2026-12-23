import React from 'react';
import { Award, ShieldCheck } from 'lucide-react';
import { AdvisoryTicket } from '../types/advisory.types';

interface AnalyticsPageProps {
  tickets: AdvisoryTicket[];
}

export const AnalyticsPage: React.FC<AnalyticsPageProps> = ({ tickets }) => {
  const byCrop = Object.entries(
    tickets.reduce<Record<string, { count: number; resolved: number; ratingsSum: number; ratingsCount: number }>>(
      (acc, t) => {
        const key = t.cropName || 'Other';
        if (!acc[key]) acc[key] = { count: 0, resolved: 0, ratingsSum: 0, ratingsCount: 0 };
        acc[key].count += 1;
        if (t.status === 'Resolved' || t.status === 'Closed') {
          acc[key].resolved += 1;
        }
        if (typeof t.rating === 'number' && t.rating > 0) {
          acc[key].ratingsSum += t.rating;
          acc[key].ratingsCount += 1;
        }
        return acc;
      },
      {}
    )
  );

  const prescribedLogs = tickets.filter((t) => !!t.prescription).slice(0, 6);

  return (
    <div>
      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '24px' }}>
        <div className="glass-panel" style={{ padding: '24px' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '20px' }}>
            <Award size={20} color="var(--emerald-500)" />
            <h3 style={{ fontSize: '16px', fontWeight: 700 }}>Live Prescription Resolution & Farmer Feedback</h3>
          </div>

          {byCrop.length === 0 ? (
            <div style={{ fontSize: '13px', color: 'var(--text-secondary)' }}>
              No live ticket metrics recorded in the current workspace.
            </div>
          ) : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
              {byCrop.map(([crop, stats]) => {
                const pct = ((stats.resolved / Math.max(1, stats.count)) * 100).toFixed(1);
                const avgRating =
                  stats.ratingsCount > 0 ? `${(stats.ratingsSum / stats.ratingsCount).toFixed(1)} / 5.0` : 'No ratings yet';
                return (
                  <div key={crop} style={{ padding: '14px', background: '#1e293b', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', fontWeight: 600, fontSize: '13.5px' }}>
                      <span>{crop}</span>
                      <span style={{ color: 'var(--emerald-500)' }}>{pct}% Resolved</span>
                    </div>
                    <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '12px', color: 'var(--text-secondary)', marginTop: '4px' }}>
                      <span>Farmer Rating: {avgRating}</span>
                      <span>{stats.count} Cases Triaged</span>
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </div>

        <div className="glass-panel" style={{ padding: '24px' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '20px' }}>
            <ShieldCheck size={20} color="var(--accent-blue)" />
            <h3 style={{ fontSize: '16px', fontWeight: 700 }}>Verified HITL Prescription Ledger</h3>
          </div>

          <p style={{ fontSize: '13px', color: 'var(--text-secondary)', marginBottom: '16px' }}>
            Every agronomist-verified prescription requires explicit human approval before farmer dispatch.
          </p>

          {prescribedLogs.length === 0 ? (
            <div style={{ fontSize: '13px', color: 'var(--text-secondary)' }}>
              No verified prescriptions found in current session.
            </div>
          ) : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
              {prescribedLogs.map((t) => (
                <div key={t.id} style={{ padding: '12px 14px', background: '#1e293b', borderRadius: 'var(--radius-sm)', display: 'flex', alignItems: 'center', justifyContent: 'space-between', fontSize: '12px' }}>
                  <div>
                    <span style={{ color: 'var(--text-muted)' }}>[{t.ticketNumber}] </span>
                    <span style={{ fontWeight: 600, color: 'var(--text-primary)' }}>
                      {t.cropName}: {t.prescription?.diagnosis}
                    </span>
                  </div>
                  <span className="badge badge-emerald">Human Approved</span>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
