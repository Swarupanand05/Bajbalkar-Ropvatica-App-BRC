export interface BroadcastChannel {
  id: string;
  name: string;
  description?: string;
  category: string;
  subscriberCount: number;
  isPublic: boolean;
  avatarKey?: string;
  createdAt: string;
}

export interface CampaignAudience {
  type: string;
  crops?: string[];
  districts?: string[];
  talukas?: string[];
}

export interface Campaign {
  id: string;
  name: string;
  contentType: number;
  text: string;
  audience: CampaignAudience;
  status: 'Draft' | 'Queued' | 'Running' | 'Completed' | 'Failed' | 'Cancelled';
  totalTargeted: number;
  totalSent: number;
  totalDelivered: number;
  totalFailed: number;
  createdAt: string;
}
