import React, { useState, useEffect } from 'react';
import { Sprout, Plus, Search, Check, X, Edit, Trash2 } from 'lucide-react';
import { api } from '../services/api.service';

interface CropCatalogItem {
  id: string;
  name: string;
  localName: string;
  category: string;
  season: string;
  commonVarieties: string[];
  isActive: boolean;
}

export const CropCatalogManagerPage: React.FC = () => {
  const [crops, setCrops] = useState<CropCatalogItem[]>([]);
  const [loading, setLoading] = useState<boolean>(true);
  const [searchQuery, setSearchQuery] = useState<string>('');
  const [showAddModal, setShowAddModal] = useState<boolean>(false);

  // Form state
  const [name, setName] = useState<string>('');
  const [localName, setLocalName] = useState<string>('');
  const [category, setCategory] = useState<string>('CashCrop');
  const [season, setSeason] = useState<string>('Kharif');
  const [varietiesInput, setVarietiesInput] = useState<string>('');

  useEffect(() => {
    loadCrops();
  }, []);

  const loadCrops = async () => {
    setLoading(true);
    try {
      const res = await api.get('/api/admin/crops');
      if (Array.isArray(res.data)) {
        setCrops(res.data);
      }
    } catch (e) {
      console.error('Failed to load crops', e);
    } finally {
      setLoading(false);
    }
  };

  const handleCreateCrop = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim() || !localName.trim()) {
      alert('Crop Name and Marathi Local Name are required.');
      return;
    }

    try {
      const varieties = varietiesInput
        .split(',')
        .map((v) => v.trim())
        .filter((v) => v.length > 0);

      await api.post('/api/admin/crops', {
        name: name.trim(),
        localName: localName.trim(),
        category,
        season,
        commonVarieties: varieties,
        isActive: true,
      });

      setShowAddModal(false);
      setName('');
      setLocalName('');
      setVarietiesInput('');
      loadCrops();
    } catch (e: any) {
      alert(e.response?.data?.error || 'Failed to add crop to catalog.');
    }
  };

  const handleToggleActive = async (crop: CropCatalogItem) => {
    try {
      await api.put(`/api/admin/crops/${crop.id}`, {
        isActive: !crop.isActive,
      });
      setCrops((prev) =>
        prev.map((c) => (c.id === crop.id ? { ...c, isActive: !c.isActive } : c))
      );
    } catch (e) {
      alert('Failed to update crop status.');
    }
  };

  const filteredCrops = crops.filter((crop) => {
    if (!searchQuery.trim()) return true;
    const q = searchQuery.toLowerCase();
    return crop.name.toLowerCase().includes(q) || crop.localName.toLowerCase().includes(q);
  });

  return (
    <div style={{ display: 'flex', flexDirection: 'column', height: '100%', gap: '16px' }}>
      {/* Top Bar */}
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '16px' }}>
        <div style={{ position: 'relative', width: '360px' }}>
          <Search
            size={16}
            color="#94a3b8"
            style={{ position: 'absolute', left: '12px', top: '50%', transform: 'translateY(-50%)' }}
          />
          <input
            type="text"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Search crops by English or Marathi name..."
            style={{
              width: '100%',
              padding: '9px 12px 9px 36px',
              borderRadius: 'var(--radius-md)',
              background: 'var(--card-bg)',
              border: '1px solid var(--border)',
              color: '#f8fafc',
              fontSize: '13px',
            }}
          />
        </div>

        <button
          onClick={() => setShowAddModal(true)}
          className="btn btn-primary"
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: '8px',
            background: '#16a34a',
            borderColor: '#15803d',
            padding: '9px 16px',
          }}
        >
          <Plus size={16} />
          <span>Add Master Crop</span>
        </button>
      </div>

      {/* Crops Table */}
      <div
        style={{
          flex: 1,
          background: 'var(--card-bg)',
          border: '1px solid var(--border)',
          borderRadius: 'var(--radius-lg)',
          overflow: 'hidden',
          display: 'flex',
          flexDirection: 'column',
        }}
      >
        <div style={{ flex: 1, overflowY: 'auto' }}>
          {loading ? (
            <div style={{ textAlign: 'center', padding: '60px', color: '#94a3b8' }}>Loading crop catalog...</div>
          ) : filteredCrops.length === 0 ? (
            <div style={{ textAlign: 'center', padding: '60px', color: '#94a3b8' }}>No crops found.</div>
          ) : (
            <table style={{ width: '100%', borderCollapse: 'collapse', textAlign: 'left', fontSize: '13px' }}>
              <thead>
                <tr style={{ borderBottom: '1px solid var(--border)', background: 'rgba(15, 23, 42, 0.4)' }}>
                  <th style={{ padding: '12px 16px', color: '#94a3b8', fontWeight: 600 }}>CROP NAME</th>
                  <th style={{ padding: '12px 16px', color: '#94a3b8', fontWeight: 600 }}>MARATHI NAME</th>
                  <th style={{ padding: '12px 16px', color: '#94a3b8', fontWeight: 600 }}>CATEGORY</th>
                  <th style={{ padding: '12px 16px', color: '#94a3b8', fontWeight: 600 }}>SEASON</th>
                  <th style={{ padding: '12px 16px', color: '#94a3b8', fontWeight: 600 }}>POPULAR VARIETIES</th>
                  <th style={{ padding: '12px 16px', color: '#94a3b8', fontWeight: 600 }}>STATUS</th>
                  <th style={{ padding: '12px 16px', color: '#94a3b8', fontWeight: 600, textAlign: 'right' }}>ACTION</th>
                </tr>
              </thead>
              <tbody>
                {filteredCrops.map((c) => (
                  <tr key={c.id} style={{ borderBottom: '1px solid var(--border)' }}>
                    <td style={{ padding: '14px 16px', fontWeight: 700, color: '#f8fafc' }}>{c.name}</td>
                    <td style={{ padding: '14px 16px', color: '#4ade80', fontWeight: 600 }}>{c.localName}</td>
                    <td style={{ padding: '14px 16px', color: '#cbd5e1' }}>{c.category}</td>
                    <td style={{ padding: '14px 16px', color: '#cbd5e1' }}>{c.season}</td>
                    <td style={{ padding: '14px 16px', color: '#94a3b8' }}>
                      {c.commonVarieties?.join(', ') || 'Standard varieties'}
                    </td>
                    <td style={{ padding: '14px 16px' }}>
                      <span
                        style={{
                          fontSize: '11px',
                          fontWeight: 700,
                          padding: '2px 8px',
                          borderRadius: '12px',
                          background: c.isActive ? 'rgba(22, 163, 74, 0.15)' : 'rgba(239, 68, 68, 0.15)',
                          color: c.isActive ? '#4ade80' : '#f87171',
                        }}
                      >
                        {c.isActive ? 'Active' : 'Disabled'}
                      </span>
                    </td>
                    <td style={{ padding: '14px 16px', textAlign: 'right' }}>
                      <button
                        onClick={() => handleToggleActive(c)}
                        style={{
                          background: 'none',
                          border: 'none',
                          color: c.isActive ? '#f87171' : '#4ade80',
                          cursor: 'pointer',
                          fontSize: '12px',
                          fontWeight: 600,
                        }}
                      >
                        {c.isActive ? 'Disable' : 'Enable'}
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      </div>

      {/* Add Crop Modal */}
      {showAddModal && (
        <div
          style={{
            position: 'fixed',
            inset: 0,
            background: 'rgba(0, 0, 0, 0.75)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            zIndex: 100,
          }}
        >
          <div
            style={{
              width: '480px',
              background: '#0f172a',
              border: '1px solid var(--border)',
              borderRadius: 'var(--radius-lg)',
              padding: '24px',
              display: 'flex',
              flexDirection: 'column',
              gap: '16px',
            }}
          >
            <h3 style={{ fontSize: '16px', fontWeight: 800, color: '#f8fafc', margin: 0 }}>
              Add Crop to Master Catalog
            </h3>

            <form onSubmit={handleCreateCrop} style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
              <div>
                <label style={{ fontSize: '12px', color: '#94a3b8', display: 'block', marginBottom: '4px' }}>
                  English Name *
                </label>
                <input
                  type="text"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder="e.g. Chickpea, Turmeric"
                  required
                  style={{
                    width: '100%',
                    padding: '8px 12px',
                    borderRadius: 'var(--radius-md)',
                    background: '#1e293b',
                    border: '1px solid var(--border)',
                    color: '#f8fafc',
                    fontSize: '13px',
                  }}
                />
              </div>

              <div>
                <label style={{ fontSize: '12px', color: '#94a3b8', display: 'block', marginBottom: '4px' }}>
                  Marathi Local Name *
                </label>
                <input
                  type="text"
                  value={localName}
                  onChange={(e) => setLocalName(e.target.value)}
                  placeholder="उदा. हरभरा, हळद"
                  required
                  style={{
                    width: '100%',
                    padding: '8px 12px',
                    borderRadius: 'var(--radius-md)',
                    background: '#1e293b',
                    border: '1px solid var(--border)',
                    color: '#f8fafc',
                    fontSize: '13px',
                  }}
                />
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px' }}>
                <div>
                  <label style={{ fontSize: '12px', color: '#94a3b8', display: 'block', marginBottom: '4px' }}>
                    Category
                  </label>
                  <select
                    value={category}
                    onChange={(e) => setCategory(e.target.value)}
                    style={{
                      width: '100%',
                      padding: '8px 12px',
                      borderRadius: 'var(--radius-md)',
                      background: '#1e293b',
                      border: '1px solid var(--border)',
                      color: '#f8fafc',
                      fontSize: '13px',
                    }}
                  >
                    <option value="CashCrop">Cash Crop</option>
                    <option value="Cereal">Cereal</option>
                    <option value="Vegetable">Vegetable</option>
                    <option value="Horticulture">Horticulture</option>
                    <option value="Pulse">Pulse</option>
                  </select>
                </div>

                <div>
                  <label style={{ fontSize: '12px', color: '#94a3b8', display: 'block', marginBottom: '4px' }}>
                    Season
                  </label>
                  <select
                    value={season}
                    onChange={(e) => setSeason(e.target.value)}
                    style={{
                      width: '100%',
                      padding: '8px 12px',
                      borderRadius: 'var(--radius-md)',
                      background: '#1e293b',
                      border: '1px solid var(--border)',
                      color: '#f8fafc',
                      fontSize: '13px',
                    }}
                  >
                    <option value="Kharif">Kharif</option>
                    <option value="Rabi">Rabi</option>
                    <option value="Summer">Summer</option>
                    <option value="Annual">Annual</option>
                  </select>
                </div>
              </div>

              <div>
                <label style={{ fontSize: '12px', color: '#94a3b8', display: 'block', marginBottom: '4px' }}>
                  Popular Varieties (comma separated)
                </label>
                <input
                  type="text"
                  value={varietiesInput}
                  onChange={(e) => setVarietiesInput(e.target.value)}
                  placeholder="e.g. Vijay, Digvijay, JAKI-9218"
                  style={{
                    width: '100%',
                    padding: '8px 12px',
                    borderRadius: 'var(--radius-md)',
                    background: '#1e293b',
                    border: '1px solid var(--border)',
                    color: '#f8fafc',
                    fontSize: '13px',
                  }}
                />
              </div>

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '10px', marginTop: '12px' }}>
                <button
                  type="button"
                  onClick={() => setShowAddModal(false)}
                  className="btn btn-secondary"
                  style={{ padding: '8px 16px' }}
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="btn btn-primary"
                  style={{ background: '#16a34a', borderColor: '#15803d', padding: '8px 18px' }}
                >
                  Save to Catalog
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};
