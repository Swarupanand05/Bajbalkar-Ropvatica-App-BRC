export interface UserProfile {
  id: string;
  phoneNumber: string;
  fullName?: string;
  avatarKey?: string;
  role: 'Admin' | 'Consultant' | 'Customer';
  language: number;
}

export interface AuthResponse {
  accessToken: string;
  refreshToken: string;
  user: UserProfile;
}

export interface IceServerConfig {
  urls: string[];
  username?: string;
  credential?: string;
}
