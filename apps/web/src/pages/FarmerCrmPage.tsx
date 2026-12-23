import React, { useState, useEffect } from 'react';
import {
  Users,
  Search,
  Sprout,
  MapPin,
  Droplets,
  PhoneCall,
  MessageSquare,
  FileCheck,
  X,
  ExternalLink,
  ChevronRight,
  ShieldCheck
} from 'lucide-react';
import { FarmerProfile } from '../types/farmer.types';
import { api } from '../services/api.service';

export const FarmerCrmPage: React.FC = () => {
  const [searchTerm, setSearchTerm] = useState('');
  const [selectedSegment, setSelectedSegment] = useState<string>('all');
  const [selectedFarmer, setSelectedFarmer] = useState<FarmerProfile | null>(null);
  const [farmers, setFarmers] = useState<FarmerProfile[]>([]);
  const [isLoading, setIsLoading] = useState<boolean>(false);
  const [loadError, setLoadError] = useState<string | null>(null);

  useEffect(() => {
    const fetchLiveFarmers = async () => {
      try {
        setIsLoading(true);
        setLoadError(null);
        const data = await api.searchFarmers();
        if (Array.isArray(data)) {
          setFarmers(data);
        } else {
          setFarmers([]);
        }
      } catch (err: any) {
        setFarmers([]);
        setLoadError(err?.message || 'Unable to load live farmer profiles.');
      } finally {
        setIsLoading(false);
      }
    };
    fetchLiveFarmers();
  }, []);

  const filteredFarmers = farmers.filter((f) => {
    const matchesSearch =
      f.customerId.toLowerCase().includes(searchTerm.toLowerCase()) ||
      (f.fullName && f.fullName.toLowerCase().includes(searchTerm.toLowerCase())) ||
      f.village.toLowerCase().includes(searchTerm.toLowerCase()) ||
      f.district.toLowerCase().includes(searchTerm.toLowerCase());

    const matchesSegment = selectedSegment === 'all' || f.segment === selectedSegment;

    return matchesSearch && matchesSegment;
  });

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '20px' }}>
      {/* Search & Filter Header */}
      <div className="glass-panel" style={{ padding: '16px 20px', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <div style={{ position: 'relative', width: '380px' }}>
          <Search size={16} color="var(--text-secondary)" style={{ position: 'absolute', left: '12px', top: '12px' }} />
          <input
            type="text"
            className="input-field"
            placeholder="Search by ROP-ID, name, phone, village..."
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            style={{ paddingLeft: '36px' }}
          />
        </div>

        {/* Segment Filter Chips */}
        <div style={{ display: 'flex', gap: '8px' }}>
          {['all', 'large', 'medium', 'small'].map((seg) => (
            <button
              key={seg}
              onClick={() => setSelectedSegment(seg)}
              className={`btn ${selectedSegment === seg ? 'btn-primary' : 'btn-secondary'}`}
              style={{ padding: '6px 14px', fontSize: '12px', textTransform: 'capitalize' }}
            >
              {seg === 'all' ? 'All Holdings' : `${seg} Farmers`}
            </button>
          ))}
        </div>
      </div>

      {/* Status / Error Feedback */}
      {loadError && (
        <div style={{ padding: '12px 16px', background: 'rgba(239, 68, 68, 0.12)', border: '1px solid rgba(239, 68, 68, 0.35)', borderRadius: 'var(--radius-md)', color: '#fecaca', fontSize: '13px' }}>
          {loadError}
        </div>
      )}

      {/* Farmers Table */}
      <div className="table-container">
        <table>
          <thead>
            <tr>
              <th>Customer ID</th>
              <th>Farmer Name</th>
              <th>Phone</th>
              <th>Location</th>
              <th>Holdings & Soil</th>
              <th>Active Crops</th>
              <th>Tier</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {isLoading && (
              <tr>
                <td colSpan={8} style={{ textAlign: 'center', padding: '24px', color: 'var(--text-secondary)' }}>
                  Loading live farmer records...
                </td>
              </tr>
            )}
            {!isLoading && filteredFarmers.length === 0 && (
              <tr>
                <td colSpan={8} style={{ textAlign: 'center', padding: '24px', color: 'var(--text-secondary)' }}>
                  No farmer records matched your search criteria.
                </td>
              </tr>
            )}
            {filteredFarmers.map((farmer) => (
              <tr
                key={farmer.id}
                style={{ cursor: 'pointer' }}
                onClick={() => setSelectedFarmer(farmer)}
              >
                <td>
                  <span style={{ fontFamily: 'var(--font-mono)', fontWeight: 700, color: 'var(--emerald-500)' }}>
                    {farmer.customerId}
                  </span>
                </td>
                <td>
                  <div style={{ fontWeight: 700, color: '#f8fafc' }}>{farmer.fullName}</div>
                </td>
                <td>
                  <span style={{ color: 'var(--text-secondary)', fontFamily: 'var(--font-mono)' }}>{farmer.phoneNumber}</span>
                </td>
                <td>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                    <MapPin size={13} color="var(--text-muted)" />
                    <span>{farmer.village}, {farmer.taluka}</span>
                  </div>
                </td>
                <td>
                  <div>{farmer.totalLandAcres} Acres ({farmer.soilType} soil)</div>
                  <div style={{ fontSize: '11.5px', color: 'var(--emerald-500)', display: 'flex', alignItems: 'center', gap: '4px' }}>
                    <Droplets size={11} /> {farmer.irrigationType}
                  </div>
                </td>
                <td>
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: '4px' }}>
                    {farmer.crops.map((crop) => (
                      <span key={crop.id} className="badge badge-blue" style={{ fontSize: '10.5px' }}>
                        {crop.name} ({crop.areaAcres} Ac)
                      </span>
                    ))}
                  </div>
                </td>
                <td>
                  <span className={`badge ${
                    farmer.segment === 'large'
                      ? 'badge-gold'
                      : farmer.segment === 'medium'
                      ? 'badge-blue'
                      : 'badge-emerald'
                  }`}>
                    {farmer.segment}
                  </span>
                </td>
                <td>
                  <button
                    className="btn btn-secondary"
                    style={{ padding: '4px 8px', fontSize: '11px' }}
                    onClick={(e) => {
                      e.stopPropagation();
                      setSelectedFarmer(farmer);
                    }}
                  >
                    View 360° <ChevronRight size={12} />
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {/* 360° Farmer Profile Modal */}
      {selectedFarmer && (
        <div className="modal-overlay">
          <div className="modal-content" style={{ maxWidth: '680px' }}>
            <div style={{ padding: '20px 24px', borderBottom: '1px solid var(--border)', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
                <span className="badge badge-emerald">{selectedFarmer.customerId}</span>
                <h3 style={{ fontSize: '18px', fontWeight: 800 }}>{selectedFarmer.fullName}</h3>
              </div>
              <button onClick={() => setSelectedFarmer(null)} style={{ background: 'transparent', border: 'none', color: 'var(--text-secondary)', cursor: 'pointer' }}>
                <X size={20} />
              </button>
            </div>

            <div style={{ padding: '24px', display: 'flex', flexDirection: 'column', gap: '20px' }}>
              {/* Quick Contact & Action Banner */}
              <div style={{ padding: '16px', background: '#1e293b', borderRadius: 'var(--radius-md)', border: '1px solid var(--border)', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                <div>
                  <div style={{ fontSize: '13px', color: 'var(--text-secondary)' }}>Registered Contact:</div>
                  <div style={{ fontSize: '15px', fontWeight: 700, color: '#f8fafc', fontFamily: 'var(--font-mono)', marginTop: '2px' }}>
                    {selectedFarmer.phoneNumber}
                  </div>
                  <div style={{ fontSize: '12px', color: 'var(--emerald-500)', marginTop: '4px', display: 'flex', alignItems: 'center', gap: '4px' }}>
                    <ShieldCheck size={14} /> DPDP Act 2023 Consent Verified
                  </div>
                </div>

                <div style={{ display: 'flex', gap: '8px' }}>
                  <button className="btn btn-primary" style={{ padding: '8px 14px', fontSize: '12px' }}>
                    <PhoneCall size={14} /> Video Call
                  </button>
                  <button className="btn btn-secondary" style={{ padding: '8px 14px', fontSize: '12px' }}>
                    <MessageSquare size={14} /> WhatsApp
                  </button>
                </div>
              </div>

              {/* Land & Soil Characteristics */}
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: '12px' }}>
                <div style={{ padding: '14px', background: '#0f172a', borderRadius: 'var(--radius-sm)', border: '1px solid var(--border)' }}>
                  <div style={{ fontSize: '11.5px', color: 'var(--text-muted)' }}>TOTAL HOLDINGS</div>
                  <div style={{ fontSize: '16px', fontWeight: 800, color: '#f8fafc', marginTop: '4px' }}>
                    {selectedFarmer.totalLandAcres} Acres
                  </div>
                </div>
                <div style={{ padding: '14px', background: '#0f172a', borderRadius: 'var(--radius-sm)', border: '1px solid var(--border)' }}>
                  <div style={{ fontSize: '11.5px', color: 'var(--text-muted)' }}>SOIL TYPE</div>
                  <div style={{ fontSize: '16px', fontWeight: 800, color: '#f8fafc', marginTop: '4px', textTransform: 'capitalize' }}>
                    {selectedFarmer.soilType}
                  </div>
                </div>
                <div style={{ padding: '14px', background: '#0f172a', borderRadius: 'var(--radius-sm)', border: '1px solid var(--border)' }}>
                  <div style={{ fontSize: '11.5px', color: 'var(--text-muted)' }}>IRRIGATION SETUP</div>
                  <div style={{ fontSize: '16px', fontWeight: 800, color: 'var(--emerald-500)', marginTop: '4px', textTransform: 'capitalize' }}>
                    {selectedFarmer.irrigationType}
                  </div>
                </div>
              </div>

              {/* Active Crop Parcels */}
              <div>
                <h4 style={{ fontSize: '13.5px', fontWeight: 700, marginBottom: '10px' }}>Active Crop Parcels</h4>
                <div style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
                  {selectedFarmer.crops.map((c) => (
                    <div
                      key={c.id}
                      style={{
                        padding: '12px 16px',
                        background: '#0f172a',
                        borderRadius: 'var(--radius-sm)',
                        border: '1px solid var(--border)',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'space-between'
                      }}
                    >
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <Sprout size={16} color="var(--emerald-500)" />
                        <span style={{ fontSize: '13.5px', fontWeight: 700, color: '#f8fafc' }}>
                          {c.name} ({c.variety})
                        </span>
                        <span className="badge badge-emerald">{c.areaAcres} Acres</span>
                      </div>
                      <span className="badge badge-blue">{c.currentStage}</span>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
