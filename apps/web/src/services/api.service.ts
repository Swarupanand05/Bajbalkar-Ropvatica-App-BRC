export interface WebUserSummary {
  id: string;
  phoneNumber: string;
  name: string;
  displayName: string;
  avatarKey?: string | null;
  role: string;
  status: string;
  language: string;
}

export interface WebSessionResponse {
  authenticated: boolean;
  csrfToken: string;
  expiresInSeconds: number;
  user: WebUserSummary;
}

function readCookie(name: string): string | null {
  if (typeof document === 'undefined') return null;
  const escaped = name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const match = document.cookie.match(new RegExp(`(?:^|; )${escaped}=([^;]*)`));
  return match ? decodeURIComponent(match[1]) : null;
}

class ApiService {
  private baseUrl: string;
  private csrfToken: string | null = null;
  private refreshPromise: Promise<boolean> | null = null;

  constructor() {
    const configuredBase = (import.meta.env.VITE_API_URL ?? '').trim().replace(/\/+$/, '');
    if (
      import.meta.env.PROD &&
      configuredBase &&
      (configuredBase.includes('localhost') || configuredBase.includes('127.0.0.1'))
    ) {
      throw new Error('Security configuration error: production web build cannot target localhost API URLs.');
    }
    this.baseUrl = configuredBase;

    // Purge any legacy bearer token stored in localStorage during pre-BFF versions
    try {
      if (typeof window !== 'undefined' && window.localStorage) {
        window.localStorage.removeItem('ropvatika_admin_token');
      }
    } catch {
      // ignore storage errors
    }
  }

  getBaseUrl(): string {
    return this.baseUrl;
  }

  private getCsrfToken(): string | null {
    return this.csrfToken || readCookie('ropvatika_csrf');
  }

  private async request<T>(
    path: string,
    options: RequestInit = {},
    allowRefreshRetry = true
  ): Promise<T> {
    const method = (options.method ?? 'GET').toUpperCase();
    const isMutating = method === 'POST' || method === 'PUT' || method === 'PATCH' || method === 'DELETE';

    const headers: Record<string, string> = {
      'Content-Type': 'application/json',
      Accept: 'application/json',
      ...((options.headers as Record<string, string>) || {}),
    };

    if (isMutating) {
      const csrf = this.getCsrfToken();
      if (csrf) {
        headers['X-CSRF-Token'] = csrf;
      }
    }

    const res = await fetch(`${this.baseUrl}${path}`, {
      ...options,
      method,
      headers,
      credentials: 'include',
    });

    if (
      res.status === 401 &&
      allowRefreshRetry &&
      !path.startsWith('/api/auth/web/') &&
      !path.startsWith('/api/auth/otp/')
    ) {
      const refreshed = await this.refreshWebSession();
      if (refreshed) {
        return this.request<T>(path, options, false);
      }
    }

    if (!res.ok) {
      const errorBody = await res.text().catch(() => '');
      throw new Error(`HTTP Error ${res.status}: ${errorBody || res.statusText}`);
    }

    if (res.status === 204) {
      return {} as T;
    }

    return res.json();
  }

  get<T = any>(path: string): Promise<{ data: T }> {
    return this.request<T>(path, { method: 'GET' }).then(data => ({ data }));
  }

  post<T = any>(path: string, body?: any): Promise<{ data: T }> {
    return this.request<T>(path, {
      method: 'POST',
      body: body !== undefined ? JSON.stringify(body) : undefined,
    }).then(data => ({ data }));
  }

  put<T = any>(path: string, body?: any): Promise<{ data: T }> {
    return this.request<T>(path, {
      method: 'PUT',
      body: body !== undefined ? JSON.stringify(body) : undefined,
    }).then(data => ({ data }));
  }

  delete<T = any>(path: string): Promise<{ data: T }> {
    return this.request<T>(path, { method: 'DELETE' }).then(data => ({ data }));
  }

  // BFF Cookie Authentication
  async getWebSession(): Promise<WebSessionResponse | null> {
    try {
      const session = await this.request<WebSessionResponse>('/api/auth/web/session', { method: 'GET' }, true);
      if (session?.csrfToken) {
        this.csrfToken = session.csrfToken;
      }
      return session;
    } catch {
      return null;
    }
  }

  sendOtp(countryCode: string, phoneNumber: string) {
    return this.request<{ message: string; correlationId?: string }>('/api/auth/otp/send', {
      method: 'POST',
      body: JSON.stringify({ countryCode, phoneNumber }),
    }, false);
  }

  async verifyWebOtp(countryCode: string, phoneNumber: string, otp: string): Promise<WebSessionResponse> {
    const res = await this.request<WebSessionResponse>('/api/auth/web/otp/verify', {
      method: 'POST',
      body: JSON.stringify({
        countryCode,
        phoneNumber,
        otp,
        deviceId: 'admin_web_console',
        platform: 'web',
        consent: {
          termsVersion: '1.0',
          consentLanguage: 0,
          marketingConsent: false,
          dataProcessingConsent: true,
        },
      }),
    }, false);
    if (res?.csrfToken) {
      this.csrfToken = res.csrfToken;
    }
    return res;
  }

  async refreshWebSession(): Promise<boolean> {
    this.refreshPromise ??= (async () => {
      try {
        const csrf = this.getCsrfToken();
        if (!csrf) return false;
        const res = await fetch(`${this.baseUrl}/api/auth/web/refresh`, {
          method: 'POST',
          credentials: 'include',
          headers: {
            Accept: 'application/json',
            'X-CSRF-Token': csrf,
          },
        });
        if (!res.ok) return false;
        const data = (await res.json()) as WebSessionResponse;
        if (data?.csrfToken) {
          this.csrfToken = data.csrfToken;
        }
        return true;
      } catch {
        return false;
      } finally {
        this.refreshPromise = null;
      }
    })();

    return this.refreshPromise;
  }

  async logoutWeb(): Promise<void> {
    try {
      await this.request<void>('/api/auth/web/logout', { method: 'POST' }, false);
    } catch {
      // ignore network error during client session cleanup
    } finally {
      this.csrfToken = null;
    }
  }

  // Advisory Tickets
  getTickets() {
    return this.request<any[]>('/api/advisory/tickets');
  }

  assignTicket(ticketId: string, consultantId: string) {
    return this.request(`/api/advisory/tickets/${ticketId}/assign`, {
      method: 'POST',
      body: JSON.stringify({ consultantId }),
    });
  }

  prescribeTreatment(ticketId: string, prescription: {
    diagnosis: string;
    chemicalTreatment: string;
    bioAlternative: string;
    dosage: string;
    applicationTiming: string;
    precautions: string;
    followUpDays: number;
    prescriptionImageUrl?: string;
    prescriptionImageKey?: string;
  }) {
    return this.request(`/api/advisory/tickets/${ticketId}/prescribe`, {
      method: 'POST',
      body: JSON.stringify(prescription),
    });
  }

  // Farmers
  searchFarmers() {
    return this.request<any[]>('/api/farmers/search');
  }

  getFarmerProfile() {
    return this.request<any>('/api/farmers/me');
  }

  // Broadcast Channels
  getChannels() {
    return this.request<any[]>('/api/channels');
  }

  createChannel(data: { name: string; description?: string; category: string; isPublic: boolean }) {
    return this.request('/api/channels', {
      method: 'POST',
      body: JSON.stringify(data),
    });
  }

  postChannelAnnouncement(channelId: string, text: string) {
    return this.request(`/api/channels/${channelId}/posts`, {
      method: 'POST',
      body: JSON.stringify({
        clientMessageId: crypto.randomUUID(),
        messageType: 0,
        text,
      }),
    });
  }

  // Campaigns
  getCampaigns() {
    return this.request<any[]>('/api/campaigns');
  }

  createCampaign(data: any) {
    return this.request<{ id: string }>('/api/campaigns', {
      method: 'POST',
      body: JSON.stringify(data),
    });
  }

  launchCampaign(campaignId: string) {
    return this.request(`/api/campaigns/${campaignId}/launch`, {
      method: 'POST',
      body: JSON.stringify({}),
    });
  }

  getCampaignStats(campaignId: string) {
    return this.request<any>(`/api/campaigns/${campaignId}/stats`);
  }

  // Media S3 Storage Upload
  async getUploadUrl(fileName: string, contentType: string, fileSize: number, resourceType = 'advisory') {
    return this.request<{ uploadUrl: string; storageKey: string; expiresAt: string }>(
      '/api/media/upload-url',
      {
        method: 'POST',
        body: JSON.stringify({ fileName, contentType, mediaType: 1, fileSize, resourceType }),
      }
    );
  }

  async uploadFileToS3(file: File, resourceType = 'advisory'): Promise<{ storageKey: string; publicUrl: string }> {
    const uploadInfo = await this.getUploadUrl(file.name, file.type || 'image/jpeg', file.size, resourceType);
    const res = await fetch(uploadInfo.uploadUrl, {
      method: 'PUT',
      headers: {
        'Content-Type': file.type || 'image/jpeg',
      },
      body: file,
    });
    if (!res.ok) {
      throw new Error(`Failed to upload image to S3: ${res.statusText}`);
    }
    return { storageKey: uploadInfo.storageKey, publicUrl: uploadInfo.uploadUrl.split('?')[0] };
  }

  // Calling & ICE Servers
  getIceServers() {
    return this.request<any[]>('/api/calls/ice-servers');
  }

  // Phase 10 AI Vision, Vernacular Voice & Weather
  diagnoseCropImage(cropName: string, imageKeyOrUrl: string) {
    return this.request<any>('/api/ai/diagnose-image', {
      method: 'POST',
      body: JSON.stringify({ cropName, imageKeyOrUrl }),
    });
  }

  transcribeVoiceNote(audioStorageKey: string, languageHint: string = 'mr-IN') {
    return this.request<any>('/api/ai/transcribe-voice', {
      method: 'POST',
      body: JSON.stringify({ audioStorageKey, languageHint }),
    });
  }

  getSprayWindowAdvisory(district?: string, taluka?: string) {
    const params = new URLSearchParams();
    if (district) params.append('district', district);
    if (taluka) params.append('taluka', taluka);
    return this.request<any>(`/api/weather/spray-window?${params.toString()}`);
  }

  // Admin Dashboard
  getCaseStatusSummary() {
    return this.request<any>('/api/admin/case-status-summary');
  }

  getFarmerCount() {
    return this.request<any>('/api/admin/farmer-count');
  }
}

export const api = new ApiService();
