import React, { useState, useRef } from 'react';
import {
  X,
  CheckCircle,
  Sparkles,
  Upload,
  HardDrive,
  Image as ImageIcon,
  Check,
  Loader2,
  Trash2
} from 'lucide-react';
import { AdvisoryTicket } from '../../types/advisory.types';
import { api } from '../../services/api.service';

interface PrescriptionModalProps {
  ticket: AdvisoryTicket;
  onClose: () => void;
  onPrescribed: () => void;
}

export const PrescriptionModal: React.FC<PrescriptionModalProps> = ({
  ticket,
  onClose,
  onPrescribed,
}) => {
  const [diagnosis, setDiagnosis] = useState(
    ticket.aiSuggestion?.suggestedDisease || 'Early Blight (Alternaria solani)'
  );
  const [chemicalTreatment, setChemicalTreatment] = useState(
    ticket.aiSuggestion?.candidateTreatments?.[0] || 'Azoxystrobin 18.2% + Difenoconazole 11.4% SC (Amistar Top)'
  );
  const [bioAlternative, setBioAlternative] = useState('Pseudomonas fluorescens @ 5g/L or Trichoderma viride');
  const [dosage, setDosage] = useState('1 ml per Litre of water (200 ml per acre)');
  const [applicationTiming, setApplicationTiming] = useState('Early morning spray (6-9 AM) with sticking agent');
  const [precautions, setPrecautions] = useState('Remove and bury infected lower leaves before spraying. Do not spray in direct afternoon sunlight.');
  const [followUpDays, setFollowUpDays] = useState(4);
  const [prescriptionImageUrl, setPrescriptionImageUrl] = useState<string>('');
  const [prescriptionImageKey, setPrescriptionImageKey] = useState<string>('');
  const [localFileName, setLocalFileName] = useState<string>('');
  const [localFileSize, setLocalFileSize] = useState<string>('');
  const [uploadingImage, setUploadingImage] = useState<boolean>(false);
  const [loading, setLoading] = useState<boolean>(false);
  const [isDragOver, setIsDragOver] = useState<boolean>(false);

  const fileInputRef = useRef<HTMLInputElement | null>(null);

  // Handle Local File Selection (From Local Disk, Drive, or Mobile Storage)
  const handleFileSelect = async (file: File) => {
    if (!file.type.startsWith('image/')) {
      alert('Please select a valid image file (JPEG, PNG, WebP).');
      return;
    }

    setLocalFileName(file.name);
    setLocalFileSize(`${(file.size / 1024).toFixed(1)} KB`);
    setUploadingImage(true);

    // 1. Instant local preview
    const reader = new FileReader();
    reader.onload = (e) => {
      if (e.target?.result) {
        setPrescriptionImageUrl(e.target.result as string);
      }
    };
    reader.readAsDataURL(file);

    // 2. Upload to MinIO S3 in background
    try {
      const uploadRes = await api.uploadFileToS3(file);
      setPrescriptionImageKey(uploadRes.storageKey);
    } catch (err) {
      console.warn('S3 upload fallback to base64 preview: ', err);
    } finally {
      setUploadingImage(false);
    }
  };

  const handleDragDrop = (e: React.DragEvent) => {
    e.preventDefault();
    setIsDragOver(false);
    if (e.dataTransfer.files && e.dataTransfer.files.length > 0) {
      handleFileSelect(e.dataTransfer.files[0]);
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setLoading(true);
    try {
      await api.prescribeTreatment(ticket.id, {
        diagnosis,
        chemicalTreatment,
        bioAlternative,
        dosage,
        applicationTiming,
        precautions,
        followUpDays,
        prescriptionImageUrl,
        prescriptionImageKey,
      });
      onPrescribed();
      onClose();
    } catch (err: any) {
      alert(`Failed to prescribe: ${err.message}`);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="modal-overlay">
      <div className="modal-content" style={{ maxWidth: '820px' }}>
        {/* Header */}
        <div style={{ padding: '24px 28px', borderBottom: '1px solid var(--border)', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <div>
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
              <span className="badge badge-emerald">HITL Diagnostic Desk</span>
              <span style={{ fontSize: '13px', color: 'var(--text-muted)' }}>Ticket #{ticket.ticketNumber}</span>
            </div>
            <h3 style={{ fontSize: '18px', fontWeight: 700, color: 'var(--text-primary)', marginTop: '4px' }}>
              Prescribe Verified Advisory & Dosage Infographic ({ticket.cropName})
            </h3>
          </div>
          <button onClick={onClose} style={{ background: 'transparent', border: 'none', color: 'var(--text-secondary)', cursor: 'pointer' }}>
            <X size={20} />
          </button>
        </div>

        {/* Form */}
        <form onSubmit={handleSubmit} style={{ padding: '24px 28px', display: 'flex', flexDirection: 'column', gap: '18px' }}>
          {/* AI Pre-Diagnosis Banner */}
          {ticket.aiSuggestion && (
            <div style={{ padding: '14px 18px', background: 'rgba(16, 185, 129, 0.08)', border: '1px solid rgba(16, 185, 129, 0.25)', borderRadius: 'var(--radius-md)', display: 'flex', alignItems: 'center', gap: '12px' }}>
              <Sparkles size={20} color="var(--emerald-500)" />
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--emerald-500)' }}>
                  AI Confidence Score: {((ticket.aiSuggestion.confidenceScore || 0.88) * 100).toFixed(0)}% Match
                </div>
                <div style={{ fontSize: '11.5px', color: 'var(--text-secondary)' }}>
                  Suggested Disease: {ticket.aiSuggestion.suggestedDisease}
                </div>
              </div>
            </div>
          )}

          {/* Verified Diagnosis */}
          <div>
            <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
              Agronomist Verified Diagnosis *
            </label>
            <input
              type="text"
              className="input-field"
              value={diagnosis}
              onChange={(e) => setDiagnosis(e.target.value)}
              required
            />
          </div>

          {/* Chemical vs Bio Grid */}
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '16px' }}>
            <div>
              <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
                Chemical Treatment (Recommended) *
              </label>
              <textarea
                className="input-field"
                rows={3}
                value={chemicalTreatment}
                onChange={(e) => setChemicalTreatment(e.target.value)}
                required
              />
            </div>

            <div>
              <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
                Organic / Bio Alternative
              </label>
              <textarea
                className="input-field"
                rows={3}
                value={bioAlternative}
                onChange={(e) => setBioAlternative(e.target.value)}
              />
            </div>
          </div>

          {/* Dosage & Timing */}
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '16px' }}>
            <div>
              <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
                Dosage Specification *
              </label>
              <input
                type="text"
                className="input-field"
                value={dosage}
                onChange={(e) => setDosage(e.target.value)}
                required
              />
            </div>

            <div>
              <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
                Application Timing *
              </label>
              <input
                type="text"
                className="input-field"
                value={applicationTiming}
                onChange={(e) => setApplicationTiming(e.target.value)}
                required
              />
            </div>
          </div>

          {/* 🖼️ Upload Treatment Dose Image from Local Storage / Drive */}
          <div style={{ padding: '18px', background: '#1e293b', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)' }}>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '12px' }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <HardDrive size={18} color="var(--emerald-500)" />
                <label style={{ fontSize: '13.5px', fontWeight: 700, color: 'var(--text-primary)' }}>
                  Attach Treatment Dose Image / Spray Chart (Local Disk or Drive)
                </label>
              </div>
              <span className="badge badge-emerald">Direct Local Upload</span>
            </div>

            {/* Hidden Native File Input */}
            <input
              type="file"
              ref={fileInputRef}
              accept="image/png, image/jpeg, image/webp"
              style={{ display: 'none' }}
              onChange={(e) => {
                if (e.target.files && e.target.files.length > 0) {
                  handleFileSelect(e.target.files[0]);
                }
              }}
            />

            {/* Drag & Drop Upload Dropzone */}
            <div
              onDragOver={(e) => {
                e.preventDefault();
                setIsDragOver(true);
              }}
              onDragLeave={() => setIsDragOver(false)}
              onDrop={handleDragDrop}
              onClick={() => fileInputRef.current?.click()}
              style={{
                border: isDragOver ? '2px dashed var(--emerald-500)' : '2px dashed rgba(148, 163, 184, 0.3)',
                background: isDragOver ? 'rgba(16, 185, 129, 0.1)' : '#0f172a',
                borderRadius: 'var(--radius-md)',
                padding: '20px',
                textAlign: 'center',
                cursor: 'pointer',
                transition: 'all 0.2s ease',
                marginBottom: '14px',
              }}
            >
              <div style={{ width: '44px', height: '44px', borderRadius: '50%', background: '#1e293b', display: 'flex', alignItems: 'center', justifyContent: 'center', margin: '0 auto 10px' }}>
                <Upload size={22} color="var(--emerald-500)" />
              </div>
              <div style={{ fontSize: '13.5px', fontWeight: 600, color: 'var(--text-primary)' }}>
                Click to Browse Local Storage / Drive or Drag & Drop Image Here
              </div>
              <div style={{ fontSize: '11.5px', color: 'var(--text-secondary)', marginTop: '4px' }}>
                Supports PNG, JPG, JPEG, WebP (Dosage Charts, Spray Tables, Bottle Labels)
              </div>
            </div>

            {/* Direct S3/MinIO Dosage Chart Upload */}

            {/* Live Attached Image Preview Box */}
            {prescriptionImageUrl && (
              <div style={{ display: 'flex', alignItems: 'center', gap: '14px', background: '#0f172a', padding: '12px 16px', borderRadius: 'var(--radius-md)', border: '1px solid rgba(16, 185, 129, 0.3)' }}>
                <img
                  src={prescriptionImageUrl}
                  alt="Dosage Infographic Preview"
                  style={{ width: '90px', height: '65px', objectFit: 'cover', borderRadius: '6px', border: '1px solid var(--emerald-500)' }}
                />
                <div style={{ flex: 1 }}>
                  <div style={{ fontSize: '13px', fontWeight: 700, color: '#f8fafc', display: 'flex', alignItems: 'center', gap: '6px' }}>
                    <Check size={14} color="var(--emerald-500)" />
                    {localFileName}
                    <span style={{ fontSize: '11px', color: 'var(--text-muted)', fontWeight: 500 }}>({localFileSize})</span>
                  </div>
                  <div style={{ fontSize: '11.5px', color: 'var(--emerald-500)', marginTop: '2px' }}>
                    {uploadingImage ? (
                      <span style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                        <Loader2 size={12} className="animate-spin" /> Syncing to S3 bucket...
                      </span>
                    ) : (
                      '✓ Ready — Will be rendered as high-res zoomable dosage photo in farmer\'s consultation card'
                    )}
                  </div>
                </div>
                <div style={{ display: 'flex', gap: '8px' }}>
                  <button
                    type="button"
                    onClick={() => fileInputRef.current?.click()}
                    className="btn btn-secondary"
                    style={{ padding: '6px 10px', fontSize: '11.5px' }}
                  >
                    Replace
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      setPrescriptionImageUrl('');
                      setPrescriptionImageKey('');
                    }}
                    style={{ background: 'transparent', border: 'none', color: 'var(--accent-red)', cursor: 'pointer', padding: '6px' }}
                    title="Remove Image"
                  >
                    <Trash2 size={16} />
                  </button>
                </div>
              </div>
            )}
          </div>

          {/* Precautions & Follow Up */}
          <div style={{ display: 'grid', gridTemplateColumns: '2fr 1fr', gap: '16px' }}>
            <div>
              <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
                Farmer Safety & Application Precautions
              </label>
              <input
                type="text"
                className="input-field"
                value={precautions}
                onChange={(e) => setPrecautions(e.target.value)}
              />
            </div>

            <div>
              <label style={{ fontSize: '12.5px', fontWeight: 600, color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>
                Follow-up Check (Days)
              </label>
              <input
                type="number"
                min={1}
                max={30}
                className="input-field"
                value={followUpDays}
                onChange={(e) => setFollowUpDays(parseInt(e.target.value) || 4)}
              />
            </div>
          </div>

          {/* Action Buttons */}
          <div style={{ marginTop: '12px', display: 'flex', justifyContent: 'flex-end', gap: '12px' }}>
            <button type="button" className="btn btn-secondary" onClick={onClose}>
              Cancel
            </button>
            <button type="submit" className="btn btn-primary" disabled={loading}>
              <CheckCircle size={16} />
              {loading ? 'Submitting...' : 'Issue Verified Prescription & Dosage Image'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
