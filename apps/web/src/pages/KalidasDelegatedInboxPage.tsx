import React, { useState, useEffect } from 'react';
import {
  ShieldAlert,
  Sparkles,
  Send,
  MessageSquare,
  RefreshCw,
  User,
  CheckCircle2,
  AlertCircle,
  FileText,
  Clock,
  Unlock,
  Lock,
  ChevronRight,
  Bot
} from 'lucide-react';
import { api } from '../services/api.service';

interface DelegatedSession {
  sessionId: string;
  adminName: string;
  targetPhone: string;
  targetName: string;
  startedAt: string;
  expiresAt: string;
  isActive: boolean;
}

interface ConversationItem {
  conversationId: string;
  otherUserId: string;
  otherUserName: string;
  otherUserPhone: string;
  lastMessagePreview: string;
  lastMessageAt: string;
  unreadCount: number;
}

interface MessageItem {
  id: string;
  senderId: string;
  isFromKalidas: boolean;
  text: string;
  sentAt: string;
}

export const KalidasDelegatedInboxPage: React.FC = () => {
  const [session, setSession] = useState<DelegatedSession | null>(null);
  const [loadingSession, setLoadingSession] = useState<boolean>(true);
  const [conversations, setConversations] = useState<ConversationItem[]>([]);
  const [selectedConv, setSelectedConv] = useState<ConversationItem | null>(null);
  const [messages, setMessages] = useState<MessageItem[]>([]);
  const [loadingMessages, setLoadingMessages] = useState<boolean>(false);
  
  // AI Assist & Reply state
  const [replyText, setReplyText] = useState<string>('');
  const [aiDraft, setAiDraft] = useState<string>('');
  const [aiConfidence, setAiConfidence] = useState<number | null>(null);
  const [aiChemical, setAiChemical] = useState<string>('');
  const [aiBio, setAiBio] = useState<string>('');
  const [generatingAi, setGeneratingAi] = useState<boolean>(false);
  const [sending, setSending] = useState<boolean>(false);
  const [statusMsg, setStatusMsg] = useState<string | null>(null);

  useEffect(() => {
    checkActiveSession();
  }, []);

  useEffect(() => {
    if (session) {
      loadConversations(session.sessionId);
    }
  }, [session]);

  useEffect(() => {
    if (session && selectedConv) {
      loadMessages(session.sessionId, selectedConv.conversationId);
    }
  }, [selectedConv]);

  const checkActiveSession = async () => {
    setLoadingSession(true);
    try {
      const res = await api.get('/api/admin/delegation/active');
      if (res.data?.hasActiveSession && res.data.session) {
        setSession(res.data.session);
      } else {
        setSession(null);
      }
    } catch (e) {
      console.error('Failed to query active delegated session', e);
    } finally {
      setLoadingSession(false);
    }
  };

  const startDelegatedSession = async () => {
    setLoadingSession(true);
    try {
      const res = await api.post('/api/admin/delegation/start', {
        targetPhone: '9765797782',
        reason: 'Agricultural consultation and farmer message assistance'
      });
      if (res.data?.sessionId) {
        setSession(res.data);
        setStatusMsg('Delegated session successfully started for Kalidas Bajbalkar.');
      }
    } catch (e: any) {
      alert(e.response?.data?.error || 'Failed to start delegated session.');
    } finally {
      setLoadingSession(false);
    }
  };

  const endDelegatedSession = async () => {
    if (!session) return;
    try {
      await api.post('/api/admin/delegation/end', {
        sessionId: session.sessionId,
        reason: 'Operator ended delegated session.'
      });
      setSession(null);
      setSelectedConv(null);
      setMessages([]);
      setStatusMsg('Delegated session ended.');
    } catch (e) {
      console.error('Failed to end session', e);
    }
  };

  const loadConversations = async (sessionId: string) => {
    try {
      const res = await api.get(`/api/admin/delegation/conversations?sessionId=${sessionId}`);
      if (res.data?.conversations) {
        setConversations(res.data.conversations);
        if (res.data.conversations.length > 0 && !selectedConv) {
          setSelectedConv(res.data.conversations[0]);
        }
      }
    } catch (e) {
      console.error('Failed to load delegated conversations', e);
    }
  };

  const loadMessages = async (sessionId: string, convId: string) => {
    setLoadingMessages(true);
    try {
      const res = await api.get(`/api/admin/delegation/conversations/${convId}/messages?sessionId=${sessionId}`);
      if (res.data?.messages) {
        setMessages(res.data.messages);
      }
    } catch (e) {
      console.error('Failed to load messages', e);
    } finally {
      setLoadingMessages(false);
    }
  };

  const handleGenerateAiDraft = async () => {
    if (!session || !selectedConv) return;
    setGeneratingAi(true);
    
    // Find farmer's latest inquiry text
    const farmerMsgs = messages.filter((m) => !m.isFromKalidas);
    const lastQuestion = farmerMsgs.length > 0
      ? farmerMsgs[farmerMsgs.length - 1].text
      : 'पिकावरील रोगाचे नियंत्रण कसे करावे?';

    try {
      const res = await api.post('/api/admin/delegation/ai-draft', {
        sessionId: session.sessionId,
        customerQuestion: lastQuestion,
      });

      if (res.data?.draftText) {
        setAiDraft(res.data.draftText);
        setReplyText(res.data.draftText);
        setAiConfidence(res.data.confidence);
        setAiChemical(res.data.chemical || '');
        setAiBio(res.data.bio || '');
      }
    } catch (e) {
      console.error('Failed to generate AI draft', e);
    } finally {
      setGeneratingAi(false);
    }
  };

  const handleSendMessage = async () => {
    if (!session || !selectedConv || !replyText.trim()) return;
    setSending(true);

    try {
      const res = await api.post('/api/admin/delegation/send-message', {
        sessionId: session.sessionId,
        conversationId: selectedConv.conversationId,
        recipientUserId: selectedConv.otherUserId,
        text: replyText.trim(),
        customerQuestion: selectedConv.lastMessagePreview,
        aiDraft: aiDraft || null,
        adminEditedVersion: replyText.trim() !== aiDraft ? replyText.trim() : null
      });

      if (res.data?.messageId) {
        setReplyText('');
        setAiDraft('');
        loadMessages(session.sessionId, selectedConv.conversationId);
        setStatusMsg('Message dispatched successfully as Kalidas Bajbalkar.');
      }
    } catch (e: any) {
      alert(e.response?.data?.error || 'Failed to dispatch message.');
    } finally {
      setSending(false);
    }
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', height: '100%', gap: '16px' }}>
      {/* Delegated Session Top Banner */}
      <div
        style={{
          padding: '16px 20px',
          borderRadius: 'var(--radius-lg)',
          background: session
            ? 'linear-gradient(90deg, rgba(22, 163, 74, 0.12), rgba(34, 197, 94, 0.05))'
            : 'linear-gradient(90deg, rgba(234, 179, 8, 0.12), rgba(245, 158, 11, 0.05))',
          border: session
            ? '1.5px solid rgba(22, 163, 74, 0.35)'
            : '1.5px solid rgba(245, 158, 11, 0.35)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: '14px' }}>
          <div
            style={{
              padding: '10px',
              borderRadius: '50%',
              background: session ? 'rgba(22, 163, 74, 0.2)' : 'rgba(245, 158, 11, 0.2)',
            }}
          >
            {session ? <Lock size={22} color="#16a34a" /> : <Unlock size={22} color="#f59e0b" />}
          </div>
          <div>
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
              <h3 style={{ fontSize: '15px', fontWeight: 800, color: '#f8fafc', margin: 0 }}>
                {session ? '🔐 Acting as Kalidas Bajbalkar (Customer Account: 9765797782)' : 'Kalidas Customer Account Assistance (9765797782)'}
              </h3>
              {session && (
                <span
                  style={{
                    fontSize: '11px',
                    fontWeight: 700,
                    padding: '2px 8px',
                    borderRadius: '12px',
                    background: '#16a34a',
                    color: '#ffffff',
                  }}
                >
                  DELEGATED SESSION ACTIVE
                </span>
              )}
            </div>
            <p style={{ fontSize: '12.5px', color: '#94a3b8', margin: '4px 0 0 0' }}>
              {session
                ? 'Outgoing responses are visibly delivered to the farmer from Kalidas Bajbalkar. Internal audit logs preserve Swarup / BRC_ADMIN as the actual operator.'
                : 'Start a secure short-lived delegated session to view incoming customer queries, formulate AI responses, and assist Kalidas.'}
            </p>
          </div>
        </div>

        <div>
          {session ? (
            <button
              onClick={endDelegatedSession}
              className="btn btn-secondary"
              style={{ fontSize: '12.5px', padding: '8px 16px', borderColor: '#ef4444', color: '#f87171' }}
            >
              End Delegated Session
            </button>
          ) : (
            <button
              onClick={startDelegatedSession}
              disabled={loadingSession}
              className="btn btn-primary"
              style={{ fontSize: '12.5px', padding: '8px 18px', background: '#16a34a', borderColor: '#15803d' }}
            >
              {loadingSession ? 'Connecting...' : 'Start Delegated Session'}
            </button>
          )}
        </div>
      </div>

      {statusMsg && (
        <div
          style={{
            padding: '10px 16px',
            borderRadius: 'var(--radius-md)',
            background: 'rgba(34, 197, 94, 0.15)',
            border: '1px solid rgba(34, 197, 94, 0.3)',
            color: '#86efac',
            fontSize: '12.5px',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
          }}
        >
          <span>{statusMsg}</span>
          <button
            onClick={() => setStatusMsg(null)}
            style={{ background: 'none', border: 'none', color: '#86efac', cursor: 'pointer' }}
          >
            ✕
          </button>
        </div>
      )}

      {/* Main Inbox & Chat Canvas */}
      {!session ? (
        <div
          style={{
            flex: 1,
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            justifyContent: 'center',
            background: 'var(--card-bg)',
            border: '1px solid var(--border)',
            borderRadius: 'var(--radius-lg)',
            padding: '40px',
            textAlign: 'center',
          }}
        >
          <ShieldAlert size={48} color="#f59e0b" style={{ marginBottom: '16px' }} />
          <h2 style={{ fontSize: '18px', fontWeight: 800, color: '#f8fafc', marginBottom: '8px' }}>
            Delegated Access Required
          </h2>
          <p style={{ maxWidth: '520px', fontSize: '13.5px', color: '#94a3b8', lineHeight: 1.6, marginBottom: '24px' }}>
            Kalidas Bajbalkar is a normal Customer account. To inspect messages sent to him and dispatch replies on his behalf, authenticate a short-lived delegated session authorized for BRC Admin.
          </p>
          <button
            onClick={startDelegatedSession}
            disabled={loadingSession}
            className="btn btn-primary"
            style={{ background: '#16a34a', borderColor: '#15803d', padding: '10px 24px' }}
          >
            Start Delegated Access Session (9765797782)
          </button>
        </div>
      ) : (
        <div
          style={{
            flex: 1,
            display: 'grid',
            gridTemplateColumns: '320px 1fr 340px',
            gap: '16px',
            minHeight: 0,
          }}
        >
          {/* Column 1: Conversations List */}
          <div
            style={{
              background: 'var(--card-bg)',
              border: '1px solid var(--border)',
              borderRadius: 'var(--radius-lg)',
              display: 'flex',
              flexDirection: 'column',
              overflow: 'hidden',
            }}
          >
            <div
              style={{
                padding: '14px 16px',
                borderBottom: '1px solid var(--border)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
              }}
            >
              <span style={{ fontSize: '13px', fontWeight: 700, color: '#f8fafc' }}>
                Farmer Conversations ({conversations.length})
              </span>
              <button
                onClick={() => session && loadConversations(session.sessionId)}
                style={{ background: 'none', border: 'none', color: '#94a3b8', cursor: 'pointer' }}
                title="Refresh"
              >
                <RefreshCw size={14} />
              </button>
            </div>

            <div style={{ flex: 1, overflowY: 'auto' }}>
              {conversations.length === 0 ? (
                <div style={{ padding: '32px 16px', textAlign: 'center', color: '#64748b', fontSize: '13px' }}>
                  No messages received yet.
                </div>
              ) : (
                conversations.map((c) => {
                  const isSelected = selectedConv?.conversationId === c.conversationId;
                  return (
                    <div
                      key={c.conversationId}
                      onClick={() => setSelectedConv(c)}
                      style={{
                        padding: '14px 16px',
                        borderBottom: '1px solid var(--border)',
                        cursor: 'pointer',
                        background: isSelected ? 'rgba(22, 163, 74, 0.12)' : 'transparent',
                        borderLeft: isSelected ? '3px solid #16a34a' : '3px solid transparent',
                        transition: 'all 0.15s ease',
                      }}
                    >
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline', marginBottom: '4px' }}>
                        <span style={{ fontSize: '13.5px', fontWeight: 700, color: isSelected ? '#4ade80' : '#f8fafc' }}>
                          {c.otherUserName || 'शेतकरी मित्र'}
                        </span>
                        <span style={{ fontSize: '11px', color: '#64748b' }}>
                          {c.otherUserPhone}
                        </span>
                      </div>
                      <p
                        style={{
                          fontSize: '12px',
                          color: '#94a3b8',
                          margin: 0,
                          overflow: 'hidden',
                          textOverflow: 'ellipsis',
                          whiteSpace: 'nowrap',
                        }}
                      >
                        {c.lastMessagePreview || 'New inquiry received'}
                      </p>
                    </div>
                  );
                })
              )}
            </div>
          </div>

          {/* Column 2: Chat History & Reply Composer */}
          <div
            style={{
              background: 'var(--card-bg)',
              border: '1px solid var(--border)',
              borderRadius: 'var(--radius-lg)',
              display: 'flex',
              flexDirection: 'column',
              overflow: 'hidden',
            }}
          >
            {/* Chat Header */}
            <div
              style={{
                padding: '14px 20px',
                borderBottom: '1px solid var(--border)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
              }}
            >
              <div>
                <span style={{ fontSize: '14px', fontWeight: 800, color: '#f8fafc' }}>
                  {selectedConv?.otherUserName || 'Select a farmer conversation'}
                </span>
                {selectedConv && (
                  <span style={{ fontSize: '12px', color: '#64748b', marginLeft: '8px' }}>
                    ({selectedConv.otherUserPhone})
                  </span>
                )}
              </div>
              <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <span style={{ fontSize: '11.5px', color: '#4ade80', fontWeight: 600 }}>
                  Customer sees: Kalidas Bajbalkar
                </span>
              </div>
            </div>

            {/* Messages Scroll Area */}
            <div style={{ flex: 1, padding: '20px', overflowY: 'auto', display: 'flex', flexDirection: 'column', gap: '12px' }}>
              {loadingMessages ? (
                <div style={{ textAlign: 'center', color: '#64748b', padding: '40px' }}>Loading conversation history...</div>
              ) : messages.length === 0 ? (
                <div style={{ textAlign: 'center', color: '#64748b', padding: '40px' }}>No messages in this conversation yet.</div>
              ) : (
                messages.map((m) => {
                  const isKalidas = m.isFromKalidas;
                  return (
                    <div
                      key={m.id}
                      style={{
                        alignSelf: isKalidas ? 'flex-end' : 'flex-start',
                        maxWidth: '75%',
                        padding: '12px 16px',
                        borderRadius: isKalidas ? '14px 14px 2px 14px' : '14px 14px 14px 2px',
                        background: isKalidas ? '#005c4b' : '#1e293b',
                        color: '#f8fafc',
                        border: isKalidas ? '1px solid #008069' : '1px solid var(--border)',
                      }}
                    >
                      <div style={{ fontSize: '11px', fontWeight: 700, color: isKalidas ? '#86efac' : '#94a3b8', marginBottom: '4px' }}>
                        {isKalidas ? 'Kalidas Bajbalkar (via Swarup)' : selectedConv?.otherUserName || 'Farmer'}
                      </div>
                      <div style={{ fontSize: '13.5px', lineHeight: 1.5 }}>{m.text}</div>
                      <div style={{ fontSize: '10px', color: isKalidas ? '#bbf7d0' : '#64748b', marginTop: '6px', textAlign: 'right' }}>
                        {new Date(m.sentAt).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                      </div>
                    </div>
                  );
                })
              )}
            </div>

            {/* Reply Composer */}
            <div style={{ padding: '16px', borderTop: '1px solid var(--border)', background: 'rgba(15, 23, 42, 0.4)' }}>
              <div style={{ display: 'flex', gap: '10px' }}>
                <textarea
                  value={replyText}
                  onChange={(e) => setReplyText(e.target.value)}
                  placeholder="Type your response as Kalidas Bajbalkar (or review generated AI draft)..."
                  rows={3}
                  style={{
                    flex: 1,
                    padding: '12px 14px',
                    borderRadius: 'var(--radius-md)',
                    background: '#0f172a',
                    border: '1px solid var(--border)',
                    color: '#f8fafc',
                    fontSize: '13px',
                    resize: 'none',
                  }}
                />
                <button
                  onClick={handleSendMessage}
                  disabled={sending || !replyText.trim()}
                  className="btn btn-primary"
                  style={{
                    background: '#16a34a',
                    borderColor: '#15803d',
                    padding: '0 20px',
                    display: 'flex',
                    flexDirection: 'column',
                    alignItems: 'center',
                    justifyContent: 'center',
                    gap: '4px',
                  }}
                >
                  <Send size={18} />
                  <span style={{ fontSize: '11px', fontWeight: 700 }}>Send</span>
                </button>
              </div>
            </div>
          </div>

          {/* Column 3: AI Co-Pilot & Agricultural Guidance */}
          <div
            style={{
              background: 'var(--card-bg)',
              border: '1px solid var(--border)',
              borderRadius: 'var(--radius-lg)',
              display: 'flex',
              flexDirection: 'column',
              overflow: 'hidden',
            }}
          >
            <div
              style={{
                padding: '14px 16px',
                borderBottom: '1px solid var(--border)',
                display: 'flex',
                alignItems: 'center',
                gap: '8px',
              }}
            >
              <Sparkles size={16} color="#4ade80" />
              <span style={{ fontSize: '13px', fontWeight: 800, color: '#f8fafc' }}>
                BRC Agricultural AI Assistant
              </span>
            </div>

            <div style={{ flex: 1, padding: '16px', overflowY: 'auto', display: 'flex', flexDirection: 'column', gap: '14px' }}>
              <button
                onClick={handleGenerateAiDraft}
                disabled={generatingAi || !selectedConv}
                className="btn btn-secondary"
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  gap: '8px',
                  borderColor: '#22c55e',
                  color: '#4ade80',
                  fontSize: '12.5px',
                  padding: '10px 14px',
                }}
              >
                <Bot size={16} />
                {generatingAi ? 'Generating Knowledge Draft...' : 'Generate AI Draft for Inquiry'}
              </button>

              {aiDraft && (
                <div
                  style={{
                    padding: '12px 14px',
                    borderRadius: 'var(--radius-md)',
                    background: 'rgba(22, 163, 74, 0.08)',
                    border: '1px solid rgba(22, 163, 74, 0.25)',
                  }}
                >
                  <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '8px' }}>
                    <span style={{ fontSize: '11.5px', fontWeight: 700, color: '#4ade80' }}>
                      Grounded AI Recommendation
                    </span>
                    {aiConfidence && (
                      <span style={{ fontSize: '10.5px', color: '#86efac', fontWeight: 600 }}>
                        {Math.round(aiConfidence * 100)}% match
                      </span>
                    )}
                  </div>
                  <p style={{ fontSize: '12px', color: '#cbd5e1', lineHeight: 1.5, margin: '0 0 10px 0' }}>
                    {aiDraft}
                  </p>

                  {aiChemical && (
                    <div style={{ fontSize: '11px', color: '#f59e0b', marginBottom: '4px' }}>
                      <strong>Chemical:</strong> {aiChemical}
                    </div>
                  )}

                  {aiBio && (
                    <div style={{ fontSize: '11px', color: '#4ade80', marginBottom: '8px' }}>
                      <strong>Bio Option:</strong> {aiBio}
                    </div>
                  )}

                  <button
                    onClick={() => setReplyText(aiDraft)}
                    style={{
                      width: '100%',
                      padding: '6px',
                      fontSize: '11.5px',
                      background: '#16a34a',
                      color: 'white',
                      border: 'none',
                      borderRadius: '4px',
                      cursor: 'pointer',
                      fontWeight: 600,
                    }}
                  >
                    Use in Reply
                  </button>
                </div>
              )}

              <div
                style={{
                  padding: '12px 14px',
                  borderRadius: 'var(--radius-md)',
                  background: 'rgba(15, 23, 42, 0.6)',
                  border: '1px solid var(--border)',
                }}
              >
                <span style={{ fontSize: '12px', fontWeight: 700, color: '#f8fafc', display: 'block', marginBottom: '6px' }}>
                  Auditing & Accountability
                </span>
                <p style={{ fontSize: '11.5px', color: '#94a3b8', margin: 0, lineHeight: 1.5 }}>
                  Every delegated action records Swarup / BRC_ADMIN as the operator. The customer exclusively sees Kalidas Bajbalkar as the sender.
                </p>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
