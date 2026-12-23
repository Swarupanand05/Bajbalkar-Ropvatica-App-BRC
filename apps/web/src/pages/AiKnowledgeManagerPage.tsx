import React, { useState, useEffect } from 'react';
import {
  BookOpen,
  Plus,
  Search,
  Tag,
  CheckCircle,
  Trash2,
  Edit2,
  Filter,
  RefreshCw,
  Sparkles
} from 'lucide-react';
import { api } from '../services/api.service';

interface AiKnowledgeItem {
  id: string;
  category: string;
  title: string;
  cropName: string;
  problemName: string;
  approvedGuidance: string;
  precautions: string;
  additionalNotes: string;
  tags: string[];
  language: string;
  isApproved: boolean;
  updatedAt: string;
}

export const AiKnowledgeManagerPage: React.FC = () => {
  const [items, setItems] = useState<AiKnowledgeItem[]>([]);
  const [loading, setLoading] = useState<boolean>(true);
  const [searchQuery, setSearchQuery] = useState<string>('');
  const [categoryFilter, setCategoryFilter] = useState<string>('all');
  const [showAddModal, setShowAddModal] = useState<boolean>(false);

  // Form state
  const [title, setTitle] = useState<string>('');
  const [category, setCategory] = useState<string>('Disease');
  const [cropName, setCropName] = useState<string>('Soybean');
  const [problemName, setProblemName] = useState<string>('');
  const [approvedGuidance, setApprovedGuidance] = useState<string>('');
  const [precautions, setPrecautions] = useState<string>('');
  const [tagsInput, setTagsInput] = useState<string>('');

  useEffect(() => {
    loadKnowledge();
  }, [categoryFilter]);

  const loadKnowledge = async () => {
    setLoading(true);
    try {
      let url = '/api/admin/ai-knowledge?take=100';
      if (categoryFilter !== 'all') {
        url += `&category=${encodeURIComponent(categoryFilter)}`;
      }
      const res = await api.get(url);
      if (Array.isArray(res.data)) {
        setItems(res.data);
      }
    } catch (e) {
      console.error('Failed to load AI knowledge items', e);
    } finally {
      setLoading(false);
    }
  };

  const handleCreateKnowledge = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim() || !approvedGuidance.trim()) {
      alert('Title and Approved Guidance are required.');
      return;
    }

    try {
      const tags = tagsInput
        .split(',')
        .map((t) => t.trim().toLowerCase())
        .filter((t) => t.length > 0);

      await api.post('/api/admin/ai-knowledge', {
        category,
        title: title.trim(),
        cropName: cropName.trim(),
        problemName: problemName.trim(),
        approvedGuidance: approvedGuidance.trim(),
        precautions: precautions.trim(),
        tags,
        language: 'mr',
        isApproved: true,
      });

      setShowAddModal(false);
      setTitle('');
      setProblemName('');
      setApprovedGuidance('');
      setPrecautions('');
      setTagsInput('');
      loadKnowledge();
    } catch (e) {
      alert('Failed to save knowledge item.');
    }
  };

  const handleDelete = async (id: string) => {
    if (!confirm('Are you sure you want to remove this verified knowledge entry?')) return;
    try {
      await api.delete(`/api/admin/ai-knowledge/${id}`);
      setItems((prev) => prev.filter((item) => item.id !== id));
    } catch (e) {
      alert('Failed to delete item.');
    }
  };

  const filteredItems = items.filter((item) => {
    if (!searchQuery.trim()) return true;
    const q = searchQuery.toLowerCase();
    return (
      item.title.toLowerCase().includes(q) ||
      item.cropName.toLowerCase().includes(q) ||
      item.problemName.toLowerCase().includes(q) ||
      item.approvedGuidance.toLowerCase().includes(q)
    );
  });

  return (
    <div style={{ display: 'flex', flexDirection: 'column', height: '100%', gap: '16px' }}>
      {/* Top Header Controls */}
      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          gap: '16px',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: '12px', flex: 1, maxWidth: '600px' }}>
          <div
            style={{
              position: 'relative',
              flex: 1,
            }}
          >
            <Search
              size={16}
              color="#94a3b8"
              style={{ position: 'absolute', left: '12px', top: '50%', transform: 'translateY(-50%)' }}
            />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Search approved crop treatments, diseases, Marathi terminology..."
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

          <select
            value={categoryFilter}
            onChange={(e) => setCategoryFilter(e.target.value)}
            style={{
              padding: '9px 12px',
              borderRadius: 'var(--radius-md)',
              background: 'var(--card-bg)',
              border: '1px solid var(--border)',
              color: '#f8fafc',
              fontSize: '13px',
            }}
          >
            <option value="all">All Categories</option>
            <option value="Disease">Diseases</option>
            <option value="Pest">Pests</option>
            <option value="Treatment">Treatments</option>
            <option value="Crop">Crops</option>
            <option value="Guidance">Guidelines</option>
          </select>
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
          <span>Add Approved Guidance</span>
        </button>
      </div>

      {/* Knowledge Cards Grid */}
      <div style={{ flex: 1, overflowY: 'auto' }}>
        {loading ? (
          <div style={{ textAlign: 'center', padding: '60px', color: '#94a3b8' }}>Loading agricultural knowledge...</div>
        ) : filteredItems.length === 0 ? (
          <div style={{ textAlign: 'center', padding: '60px', color: '#94a3b8' }}>
            No knowledge entries found matching your query.
          </div>
        ) : (
          <div
            style={{
              display: 'grid',
              gridTemplateColumns: 'repeat(auto-fill, minmax(360px, 1fr))',
              gap: '16px',
            }}
          >
            {filteredItems.map((item) => (
              <div
                key={item.id}
                style={{
                  background: 'var(--card-bg)',
                  border: '1px solid var(--border)',
                  borderRadius: 'var(--radius-lg)',
                  padding: '18px',
                  display: 'flex',
                  flexDirection: 'column',
                  gap: '12px',
                }}
              >
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
                  <div>
                    <span
                      style={{
                        fontSize: '11px',
                        fontWeight: 700,
                        padding: '2px 8px',
                        borderRadius: '6px',
                        background: 'rgba(22, 163, 74, 0.15)',
                        color: '#4ade80',
                        display: 'inline-block',
                        marginBottom: '6px',
                      }}
                    >
                      {item.cropName} • {item.category}
                    </span>
                    <h4 style={{ fontSize: '15px', fontWeight: 800, color: '#f8fafc', margin: 0 }}>
                      {item.title}
                    </h4>
                  </div>
                  <button
                    onClick={() => handleDelete(item.id)}
                    style={{ background: 'none', border: 'none', color: '#ef4444', cursor: 'pointer' }}
                    title="Delete"
                  >
                    <Trash2 size={16} />
                  </button>
                </div>

                <div style={{ fontSize: '13px', color: '#cbd5e1', lineHeight: 1.5 }}>
                  {item.approvedGuidance}
                </div>

                {item.precautions && (
                  <div
                    style={{
                      padding: '8px 12px',
                      borderRadius: 'var(--radius-md)',
                      background: 'rgba(245, 158, 11, 0.08)',
                      border: '1px solid rgba(245, 158, 11, 0.2)',
                      fontSize: '12px',
                      color: '#fbbf24',
                    }}
                  >
                    <strong>सूचना:</strong> {item.precautions}
                  </div>
                )}

                {item.tags?.length > 0 && (
                  <div style={{ display: 'flex', gap: '6px', flexWrap: 'wrap' }}>
                    {item.tags.map((tag) => (
                      <span
                        key={tag}
                        style={{
                          fontSize: '11px',
                          color: '#94a3b8',
                          background: 'rgba(15, 23, 42, 0.6)',
                          padding: '2px 6px',
                          borderRadius: '4px',
                        }}
                      >
                        #{tag}
                      </span>
                    ))}
                  </div>
                )}
              </div>
            ))}
          </div>
        )}
      </div>

      {/* Add Knowledge Modal */}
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
              width: '540px',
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
              Add Approved Agricultural Knowledge
            </h3>

            <form onSubmit={handleCreateKnowledge} style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
              <div>
                <label style={{ fontSize: '12px', color: '#94a3b8', display: 'block', marginBottom: '4px' }}>
                  Title *
                </label>
                <input
                  type="text"
                  value={title}
                  onChange={(e) => setTitle(e.target.value)}
                  placeholder="उदा. सोयाबीन पिवळा मोझॅक नियंत्रण"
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
                    Crop Name
                  </label>
                  <input
                    type="text"
                    value={cropName}
                    onChange={(e) => setCropName(e.target.value)}
                    placeholder="Soybean / ऊस / डाळिंब"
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
                    <option value="Disease">Disease</option>
                    <option value="Pest">Pest</option>
                    <option value="Treatment">Treatment</option>
                    <option value="Guidance">Guidance</option>
                  </select>
                </div>
              </div>

              <div>
                <label style={{ fontSize: '12px', color: '#94a3b8', display: 'block', marginBottom: '4px' }}>
                  Approved Guidance / Treatment *
                </label>
                <textarea
                  rows={4}
                  value={approvedGuidance}
                  onChange={(e) => setApprovedGuidance(e.target.value)}
                  placeholder="रासायनिक व जैविक उपाययोजना, अचूक प्रमाण (मिली/लिटर) आणि फवारणीची वेळ..."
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
                  Precautions
                </label>
                <input
                  type="text"
                  value={precautions}
                  onChange={(e) => setPrecautions(e.target.value)}
                  placeholder="उदा. फवारणी सकाळी किंवा संध्याकाळी करावी, जमीन ओलसर असावी"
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
                  Tags (comma separated)
                </label>
                <input
                  type="text"
                  value={tagsInput}
                  onChange={(e) => setTagsInput(e.target.value)}
                  placeholder="soybean, yellow_mosaic, thiamethoxam"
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
                  Save Knowledge
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};
