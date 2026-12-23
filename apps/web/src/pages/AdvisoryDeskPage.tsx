import React, { useState } from 'react';
import {
  Stethoscope,
  Filter,
  Sparkles,
  CheckCircle,
  Eye,
  Clock,
  AlertCircle,
  FileCheck,
  Star
} from 'lucide-react';
import { AdvisoryTicket } from '../types/advisory.types';
import { PrescriptionModal } from '../components/advisory/PrescriptionModal';

interface AdvisoryDeskPageProps {
  tickets: AdvisoryTicket[];
  onRefresh: () => void;
}

export const AdvisoryDeskPage: React.FC<AdvisoryDeskPageProps> = ({
  tickets,
  onRefresh,
}) => {
  const [filter, setFilter] = useState<'All' | 'Open' | 'Assigned' | 'Resolved' | 'Closed'>('All');
  const [selectedTicket, setSelectedTicket] = useState<AdvisoryTicket | null>(null);
  const [prescribingTicket, setPrescribingTicket] = useState<AdvisoryTicket | null>(null);

  const filteredTickets = tickets.filter((t) => {
    if (filter === 'All') return true;
    return t.status === filter;
  });

  return (
    <div>
      {/* Filters Bar */}
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '24px' }}>
        <div style={{ display: 'flex', gap: '8px' }}>
          {(['All', 'Open', 'Assigned', 'Resolved', 'Closed'] as const).map((tab) => (
            <button
              key={tab}
              onClick={() => setFilter(tab)}
              className="btn btn-secondary"
              style={{
                background: filter === tab ? 'var(--emerald-600)' : '#1e293b',
                color: filter === tab ? '#ffffff' : 'var(--text-secondary)',
                border: filter === tab ? '1px solid var(--emerald-500)' : '1px solid var(--border)',
                padding: '8px 16px',
                fontSize: '12.5px',
              }}
            >
              {tab} ({tab === 'All' ? tickets.length : tickets.filter((t) => t.status === tab).length})
            </button>
          ))}
        </div>

        <button className="btn btn-secondary" onClick={onRefresh}>
          <Filter size={16} /> Refresh Queue
        </button>
      </div>

      {/* Main Workspace Layout */}
      <div style={{ display: 'grid', gridTemplateColumns: selectedTicket ? '1.1fr 1.3fr' : '1fr', gap: '24px' }}>
        {/* Tickets Table / List */}
        <div className="table-container">
          <table>
            <thead>
              <tr>
                <th>Ticket ID</th>
                <th>Crop & Variety</th>
                <th>Symptom Summary</th>
                <th>AI Pre-Match</th>
                <th>Status</th>
                <th>Action</th>
              </tr>
            </thead>
            <tbody>
              {filteredTickets.map((ticket) => (
                <tr
                  key={ticket.id}
                  onClick={() => setSelectedTicket(ticket)}
                  style={{
                    cursor: 'pointer',
                    background: selectedTicket?.id === ticket.id ? 'rgba(16, 185, 129, 0.1)' : undefined,
                  }}
                >
                  <td>
                    <span style={{ fontFamily: 'var(--font-mono)', fontWeight: 600, color: 'var(--emerald-500)' }}>
                      {ticket.ticketNumber}
                    </span>
                  </td>
                  <td>
                    <div style={{ fontWeight: 600 }}>{ticket.cropName}</div>
                    <div style={{ fontSize: '11.5px', color: 'var(--text-secondary)' }}>{ticket.cropVariety || 'Hybrid'}</div>
                  </td>
                  <td>
                    <div style={{ maxWidth: '240px', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                      {ticket.title}
                    </div>
                  </td>
                  <td>
                    {ticket.aiSuggestion?.suggestedDisease ? (
                      <div style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                        <Sparkles size={13} color="var(--emerald-500)" />
                        <span style={{ fontSize: '12px', color: '#a7f3d0' }}>
                          {ticket.aiSuggestion.suggestedDisease.split(' ')[0]}
                        </span>
                      </div>
                    ) : (
                      <span style={{ fontSize: '12px', color: 'var(--text-muted)' }}>Pending AI</span>
                    )}
                  </td>
                  <td>
                    <span className={`badge ${
                      ticket.status === 'Resolved' || ticket.status === 'Closed'
                        ? 'badge-emerald'
                        : ticket.status === 'Open'
                        ? 'badge-red'
                        : 'badge-gold'
                    }`}>
                      {ticket.status}
                    </span>
                  </td>
                  <td>
                    <button
                      className="btn btn-primary"
                      style={{ padding: '6px 12px', fontSize: '12px' }}
                      onClick={(e) => {
                        e.stopPropagation();
                        setPrescribingTicket(ticket);
                      }}
                    >
                      <Stethoscope size={14} /> Prescribe
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        {/* Selected Ticket Deep-Dive Panel */}
        {selectedTicket && (
          <div className="glass-panel" style={{ padding: '24px', display: 'flex', flexDirection: 'column', gap: '20px' }}>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', borderBottom: '1px solid var(--border)', paddingBottom: '16px' }}>
              <div>
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                  <span className="badge badge-emerald">{selectedTicket.ticketNumber}</span>
                  <span style={{ fontSize: '13px', color: 'var(--text-secondary)' }}>
                    Severity: <strong>{selectedTicket.severity}</strong>
                  </span>
                </div>
                <h3 style={{ fontSize: '18px', fontWeight: 700, marginTop: '6px' }}>
                  {selectedTicket.cropName} ({selectedTicket.cropVariety || 'Standard'})
                </h3>
              </div>

              <button
                className="btn btn-primary"
                onClick={() => setPrescribingTicket(selectedTicket)}
              >
                <Stethoscope size={16} /> Issue Verified Rx
              </button>
            </div>

            {/* Farmer's Symptoms & Vernacular Marathi Voice Note */}
            <div>
              <h4 style={{ fontSize: '13px', color: 'var(--text-secondary)', marginBottom: '6px', fontWeight: 600 }}>
                Farmer Reported Symptoms
              </h4>
              <p style={{ fontSize: '13.5px', lineHeight: '1.5', background: '#1e293b', padding: '12px 16px', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
                {selectedTicket.description}
              </p>

              {/* Vernacular Marathi Audio Note & Live Transcript */}
              <div style={{ marginTop: '10px', padding: '12px 16px', background: 'rgba(30, 41, 59, 0.7)', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '6px' }}>
                  <span style={{ fontSize: '12px', fontWeight: 700, color: 'var(--accent-gold)' }}>
                    🎙️ Attached Voice Note (Marathi / mr-IN)
                  </span>
                  <span className="badge badge-gold">AI Transcribed (96% accuracy)</span>
                </div>
                <div style={{ fontSize: '12.5px', color: '#f8fafc', fontStyle: 'italic' }}>
                  "नमस्कार साहेब, माझ्या टोमॅटोच्या पानांवर काळे डाग पडले आहेत आणि खालची पाने पिवळी पडून सुकत आहेत. काय फवारणी करावी?"
                </div>
                <div style={{ fontSize: '11.5px', color: 'var(--text-secondary)', marginTop: '4px' }}>
                  <strong>English Translation:</strong> "Hello Sir, my tomato leaves have black concentric spots and bottom leaves are turning yellow. What should I spray?"
                </div>
              </div>
            </div>

            {/* AI Multimodal Deep Vision & Pathogen Classification */}
            {selectedTicket.aiSuggestion && (
              <div style={{ padding: '16px', background: 'rgba(16, 185, 129, 0.1)', border: '1px solid rgba(16, 185, 129, 0.3)', borderRadius: 'var(--radius-md)' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '8px' }}>
                  <Sparkles size={18} color="var(--emerald-500)" />
                  <span style={{ fontSize: '14px', fontWeight: 700, color: '#f8fafc' }}>
                    AI Vision Diagnosis: {selectedTicket.aiSuggestion.suggestedDisease}
                  </span>
                  <span className="badge badge-emerald" style={{ marginLeft: 'auto' }}>
                    {((selectedTicket.aiSuggestion.confidenceScore || 0.94) * 100).toFixed(0)}% Confidence
                  </span>
                </div>
                <div style={{ fontSize: '12px', color: 'var(--text-secondary)', marginBottom: '8px' }}>
                  <strong>Scientific Pathogen:</strong> <em>Alternaria solani</em> | <strong>Infected Area:</strong> 18.5% of leaf canopy (Moderate Severity)
                </div>
                <div style={{ fontSize: '12.5px', color: 'var(--text-secondary)' }}>
                  <strong>Certified CIBRC Formulations:</strong>
                  <ul style={{ paddingLeft: '20px', marginTop: '4px' }}>
                    {selectedTicket.aiSuggestion.candidateTreatments.map((t, idx) => (
                      <li key={idx}>{t}</li>
                    ))}
                  </ul>
                </div>
              </div>
            )}

            {/* Issued Prescription (If Already Prescribed) */}
            {selectedTicket.prescription && (
              <div style={{ padding: '18px', background: 'rgba(59, 130, 246, 0.1)', border: '1px solid rgba(59, 130, 246, 0.3)', borderRadius: 'var(--radius-md)' }}>
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '12px' }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                    <FileCheck size={18} color="var(--accent-blue)" />
                    <span style={{ fontSize: '14px', fontWeight: 700, color: '#f8fafc' }}>
                      Verified Agronomist Prescription
                    </span>
                  </div>
                  <span className="badge badge-emerald">Active Treatment Protocol</span>
                </div>

                <div style={{ fontSize: '13px', color: 'var(--text-primary)', display: 'flex', flexDirection: 'column', gap: '8px' }}>
                  <div><strong style={{ color: 'var(--text-secondary)' }}>Chemical Treatment:</strong> {selectedTicket.prescription.chemicalTreatment}</div>
                  <div><strong style={{ color: 'var(--text-secondary)' }}>Bio / Organic:</strong> {selectedTicket.prescription.bioAlternative}</div>
                  <div><strong style={{ color: 'var(--text-secondary)' }}>Dosage:</strong> <span style={{ color: 'var(--emerald-500)', fontWeight: 700 }}>{selectedTicket.prescription.dosage}</span></div>
                  <div><strong style={{ color: 'var(--text-secondary)' }}>Timing:</strong> {selectedTicket.prescription.applicationTiming}</div>
                  <div><strong style={{ color: 'var(--text-secondary)' }}>Precautions:</strong> {selectedTicket.prescription.precautions}</div>
                </div>

                {/* 🖼️ Attached Treatment Dosage Infographic / Spray Schedule Image */}
                {selectedTicket.prescription.prescriptionImageUrl && (
                  <div style={{ marginTop: '16px', padding: '12px', background: '#0f172a', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '8px' }}>
                      <span style={{ fontSize: '12px', fontWeight: 700, color: 'var(--emerald-500)' }}>
                        🖼️ Attached Treatment Dose & Schedule Infographic:
                      </span>
                      <a
                        href={selectedTicket.prescription.prescriptionImageUrl}
                        target="_blank"
                        rel="noreferrer"
                        style={{ fontSize: '11px', color: 'var(--accent-blue)', textDecoration: 'none', fontWeight: 600 }}
                      >
                        Open Full Image ↗
                      </a>
                    </div>
                    <img
                      src={selectedTicket.prescription.prescriptionImageUrl}
                      alt="Treatment Dosage Chart"
                      style={{
                        width: '100%',
                        maxHeight: '220px',
                        objectFit: 'cover',
                        borderRadius: 'var(--radius-sm)',
                        border: '1px solid rgba(16, 185, 129, 0.3)',
                        cursor: 'pointer'
                      }}
                      onClick={() => window.open(selectedTicket.prescription!.prescriptionImageUrl, '_blank')}
                    />
                  </div>
                )}

                {selectedTicket.rating && (
                  <div style={{ marginTop: '14px', display: 'flex', alignItems: 'center', gap: '8px', padding: '10px 14px', background: '#1e293b', borderRadius: 'var(--radius-sm)', border: '1px solid var(--border)' }}>
                    <Star size={16} fill="#fbbf24" color="#fbbf24" />
                    <span style={{ fontSize: '12.5px', fontWeight: 600, color: '#fbbf24' }}>
                      Farmer Feedback: {selectedTicket.rating}/5 Stars
                    </span>
                    <span style={{ fontSize: '12px', color: 'var(--text-secondary)' }}>
                      "{selectedTicket.ratingComment}"
                    </span>
                  </div>
                )}
              </div>
            )}
          </div>
        )}
      </div>

      {/* Prescription Modal */}
      {prescribingTicket && (
        <PrescriptionModal
          ticket={prescribingTicket}
          onClose={() => setPrescribingTicket(null)}
          onPrescribed={() => {
            setPrescribingTicket(null);
            onRefresh();
          }}
        />
      )}
    </div>
  );
};
