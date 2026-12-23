import React, { useState, useEffect, useCallback } from 'react';
import { Shell } from './components/layout/Shell';
import { NavItem } from './components/layout/Sidebar';
import { DashboardPage } from './pages/DashboardPage';
import { AdvisoryDeskPage } from './pages/AdvisoryDeskPage';
import { FarmerCrmPage } from './pages/FarmerCrmPage';
import { BroadcastStudioPage } from './pages/BroadcastStudioPage';
import { ChannelsManagerPage } from './pages/ChannelsManagerPage';
import { WebRtcCallingPage } from './pages/WebRtcCallingPage';
import { AnalyticsPage } from './pages/AnalyticsPage';
import { KalidasDelegatedInboxPage } from './pages/KalidasDelegatedInboxPage';
import { AiKnowledgeManagerPage } from './pages/AiKnowledgeManagerPage';
import { CropCatalogManagerPage } from './pages/CropCatalogManagerPage';
import { BotStudioPage } from './pages/BotStudioPage';
import { AdminStatusPage } from './pages/AdminStatusPage';
import { AdvisoryTicket } from './types/advisory.types';
import { api, WebUserSummary } from './services/api.service';
import { signalRService } from './services/signalr.service';
import { Lock, Sprout, ShieldCheck, KeyRound, Loader2 } from 'lucide-react';

export const App: React.FC = () => {
  const [checkingSession, setCheckingSession] = useState<boolean>(true);
  const [currentUser, setCurrentUser] = useState<WebUserSummary | null>(null);
  const [currentTab, setCurrentTab] = useState<NavItem>('dashboard');
  const [tickets, setTickets] = useState<AdvisoryTicket[]>([]);

  // Staff Login form state (zero hardcoded credentials or mock shortcuts)
  const [phoneInput, setPhoneInput] = useState<string>('');
  const [otpInput, setOtpInput] = useState<string>('');
  const [otpSent, setOtpSent] = useState<boolean>(false);
  const [authSubmitting, setAuthSubmitting] = useState<boolean>(false);
  const [authError, setAuthError] = useState<string | null>(null);

  const isAuthenticated = currentUser !== null;
  const userRole = currentUser?.role ?? '';
  const isAdmin =
    userRole === 'Admin' || userRole === 'BRCAdmin' || userRole === 'SuperAdmin';

  const fetchTickets = useCallback(async () => {
    try {
      const liveTickets = await api.getTickets();
      if (Array.isArray(liveTickets)) {
        setTickets(liveTickets);
      }
    } catch (err) {
      console.warn('Unable to load live advisory tickets:', err);
    }
  }, []);

  // Restore real HttpOnly cookie session on initial load
  useEffect(() => {
    let mounted = true;
    (async () => {
      try {
        const session = await api.getWebSession();
        if (mounted && session?.authenticated && session.user) {
          setCurrentUser(session.user);
        }
      } finally {
        if (mounted) {
          setCheckingSession(false);
        }
      }
    })();

    return () => {
      mounted = false;
    };
  }, []);

  // Load live operational data & connect SignalR strictly after authentication
  useEffect(() => {
    if (!isAuthenticated) {
      setTickets([]);
      signalRService.stop();
      return;
    }

    fetchTickets();
    signalRService.start();
    signalRService.onReceiveMessage(() => {
      // Trigger live ticket refresh when real-time messages arrive
    });

    return () => {
      signalRService.stop();
    };
  }, [isAuthenticated, fetchTickets]);

  const handleSendOtp = async (e: React.FormEvent) => {
    e.preventDefault();
    setAuthError(null);
    const cleaned = phoneInput.replace(/\D/g, '');
    if (cleaned.length < 10 || cleaned.length > 15) {
      setAuthError('Please enter a valid registered 10-digit staff mobile number.');
      return;
    }

    setAuthSubmitting(true);
    try {
      await api.sendOtp('+91', cleaned);
      setOtpSent(true);
    } catch (err: any) {
      setAuthError(err?.message || 'Unable to dispatch OTP. Verify connectivity and permissions.');
    } finally {
      setAuthSubmitting(false);
    }
  };

  const handleVerifyOtp = async (e: React.FormEvent) => {
    e.preventDefault();
    setAuthError(null);
    const cleanedPhone = phoneInput.replace(/\D/g, '');
    const cleanedOtp = otpInput.trim();
    if (cleanedOtp.length < 4) {
      setAuthError('Please enter the verification OTP sent to your mobile.');
      return;
    }

    setAuthSubmitting(true);
    try {
      const session = await api.verifyWebOtp('+91', cleanedPhone, cleanedOtp);
      setCurrentUser(session.user);
      setOtpInput('');
      setOtpSent(false);
    } catch (err: any) {
      setAuthError(err?.message || 'Authentication failed. Check OTP or staff role authorization.');
    } finally {
      setAuthSubmitting(false);
    }
  };

  const handleLogout = async () => {
    await signalRService.stop();
    await api.logoutWeb();
    setCurrentUser(null);
    setTickets([]);
    setCurrentTab('dashboard');
  };

  const getPageTitle = (): string => {
    switch (currentTab) {
      case 'dashboard':
        return 'Agronomist Control Dashboard';
      case 'advisory':
        return 'Crop Health Diagnostic & Triage Desk';
      case 'crm':
        return 'Farmer CRM & Crop Directory';
      case 'kalidas-inbox':
        return 'Kalidas Bajbalkar Assistance Desk (Act-As)';
      case 'ai-knowledge':
        return 'Approved Agricultural AI Knowledge Base';
      case 'crop-catalog':
        return 'Master Crop Catalog Management';
      case 'bot':
        return 'WhatsApp Crop Advisory Bot Studio';
      case 'campaigns':
        return 'Targeted Advisory Campaigns';
      case 'channels':
        return 'Agronomist Broadcast Channels';
      case 'calls':
        return 'Live WebRTC Tele-Consultation Desk';
      case 'analytics':
        return 'Crop Disease & Efficacy Analytics';
      case 'admin':
        return 'Admin · Case Status Overview';
      default:
        return 'Agronomist Control Dashboard';
    }
  };

  const getPageSubtitle = (): string => {
    switch (currentTab) {
      case 'dashboard':
        return 'Live overview of incoming cases, prescriptions, and farmer engagement.';
      case 'advisory':
        return 'Human-in-the-Loop verified diagnosis and chemical/bio dosage builder.';
      case 'crm':
        return 'Comprehensive farmer database with acreage, soil, irrigation, and crop lifecycle.';
      case 'kalidas-inbox':
        return 'Assisting Kalidas customer account via authorized delegated access session.';
      case 'ai-knowledge':
        return 'Manage verified treatments, dosages, precautions, and Marathi agricultural terminology.';
      case 'crop-catalog':
        return 'Define master crops, Marathi local names, and varieties available in Customer App.';
      case 'bot':
        return 'Monitor conversational WhatsApp bot and Marathi speech synthesis.';
      case 'campaigns':
        return 'Dispatch targeted advisory notifications filtered by crop and district.';
      case 'channels':
        return 'Targeted agricultural crop notices and localized weather alerts.';
      case 'calls':
        return 'Direct 1-to-1 video/audio calling with farmers in the field.';
      case 'analytics':
        return 'Treatment success rates, farmer satisfaction, and AI training archival metrics.';
      case 'admin':
        return 'Live count of Open, Assigned, In-Progress, Resolved and Closed cases across the network.';
      default:
        return '';
    }
  };

  if (checkingSession) {
    return (
      <div style={{ minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center', background: '#0b141a', color: '#e2e8f0' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: '10px', fontSize: '15px' }}>
          <Loader2 size={20} className="animate-spin" />
          <span>Verifying secure session...</span>
        </div>
      </div>
    );
  }

  if (!isAuthenticated) {
    return (
      <div style={{ minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center', background: 'linear-gradient(135deg, #0b141a 0%, #0f172a 100%)', padding: '24px' }}>
        <div className="glass-panel" style={{ width: '100%', maxWidth: '420px', padding: '32px', border: '1px solid rgba(16, 185, 129, 0.25)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '12px', marginBottom: '20px' }}>
            <div style={{ padding: '10px', borderRadius: '12px', background: 'rgba(16, 185, 129, 0.15)', color: '#10b981' }}>
              <Sprout size={26} />
            </div>
            <div>
              <h1 style={{ fontSize: '18px', fontWeight: 800, color: '#f8fafc', margin: 0 }}>बजबळकर रोपवाटिका & कन्सल्टन्सी</h1>
              <p style={{ fontSize: '12.5px', color: '#94a3b8', margin: '2px 0 0' }}>Staff & Agronomist Operations Sign In</p>
            </div>
          </div>

          <div style={{ padding: '10px 12px', background: 'rgba(59, 130, 246, 0.1)', border: '1px solid rgba(59, 130, 246, 0.25)', borderRadius: '8px', marginBottom: '20px', display: 'flex', alignItems: 'center', gap: '8px' }}>
            <ShieldCheck size={16} color="#60a5fa" />
            <span style={{ fontSize: '12px', color: '#bfdbfe' }}>Protected by HttpOnly Session & Role Authorization (BRCAdmin / Consultant)</span>
          </div>

          {authError && (
            <div style={{ padding: '10px 12px', background: 'rgba(239, 68, 68, 0.15)', border: '1px solid rgba(239, 68, 68, 0.35)', borderRadius: '8px', marginBottom: '16px', fontSize: '12.5px', color: '#fecaca' }}>
              {authError}
            </div>
          )}

          {!otpSent ? (
            <form onSubmit={handleSendOtp} style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
              <div>
                <label style={{ display: 'block', fontSize: '12.5px', fontWeight: 600, color: '#cbd5e1', marginBottom: '6px' }}>
                  Registered Staff Phone Number (+91)
                </label>
                <input
                  type="tel"
                  className="input-field"
                  placeholder="Enter 10-digit mobile number"
                  value={phoneInput}
                  onChange={(e) => setPhoneInput(e.target.value)}
                  autoComplete="tel"
                  required
                />
              </div>
              <button type="submit" className="btn btn-primary" disabled={authSubmitting}>
                <Lock size={15} />
                {authSubmitting ? 'Sending OTP...' : 'Request OTP'}
              </button>
            </form>
          ) : (
            <form onSubmit={handleVerifyOtp} style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
              <div>
                <label style={{ display: 'block', fontSize: '12.5px', fontWeight: 600, color: '#cbd5e1', marginBottom: '6px' }}>
                  Verification OTP
                </label>
                <input
                  type="text"
                  className="input-field"
                  placeholder="Enter verification code"
                  value={otpInput}
                  onChange={(e) => setOtpInput(e.target.value)}
                  autoComplete="one-time-code"
                  required
                />
              </div>
              <div style={{ display: 'flex', gap: '10px' }}>
                <button type="submit" className="btn btn-primary" style={{ flex: 1 }} disabled={authSubmitting}>
                  <KeyRound size={15} />
                  {authSubmitting ? 'Verifying...' : 'Verify & Sign In'}
                </button>
                <button
                  type="button"
                  className="btn btn-secondary"
                  onClick={() => {
                    setOtpSent(false);
                    setOtpInput('');
                    setAuthError(null);
                  }}
                >
                  Change Number
                </button>
              </div>
            </form>
          )}
        </div>
      </div>
    );
  }

  return (
    <Shell
      currentTab={currentTab}
      onSelectTab={setCurrentTab}
      title={getPageTitle()}
      subtitle={getPageSubtitle()}
      onLogout={handleLogout}
      userRole={userRole}
    >
      {currentTab === 'dashboard' && (
        <DashboardPage
          tickets={tickets}
          isAdmin={isAdmin}
          onOpenAdvisoryDesk={() => setCurrentTab('advisory')}
          onOpenCallingDesk={() => setCurrentTab('calls')}
        />
      )}
      {currentTab === 'advisory' && (
        <AdvisoryDeskPage
          tickets={tickets}
          onRefresh={fetchTickets}
        />
      )}
      {currentTab === 'kalidas-inbox' && <KalidasDelegatedInboxPage />}
      {currentTab === 'ai-knowledge' && <AiKnowledgeManagerPage />}
      {currentTab === 'crop-catalog' && <CropCatalogManagerPage />}
      {currentTab === 'crm' && <FarmerCrmPage />}
      {currentTab === 'bot' && <BotStudioPage />}
      {currentTab === 'campaigns' && <BroadcastStudioPage />}
      {currentTab === 'channels' && <ChannelsManagerPage />}
      {currentTab === 'calls' && <WebRtcCallingPage />}
      {currentTab === 'analytics' && <AnalyticsPage tickets={tickets} />}
      {currentTab === 'admin' && isAdmin && <AdminStatusPage />}
    </Shell>
  );
};
