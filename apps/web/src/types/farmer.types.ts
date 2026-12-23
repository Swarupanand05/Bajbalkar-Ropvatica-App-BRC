export interface CropHolding {
  id: string;
  name: string;
  variety: string;
  areaAcres: number;
  currentStage: 'sowing' | 'vegetative' | 'flowering' | 'fruit_setting' | 'harvest';
}

export interface FarmerProfile {
  id: string;
  userId: string;
  customerId: string;
  fullName?: string;
  phoneNumber?: string;
  totalLandAcres: number;
  irrigationType: 'drip' | 'sprinkler' | 'flood' | 'rainfed';
  soilType: 'black' | 'red' | 'alluvial' | 'sandy' | 'loamy';
  village: string;
  taluka: string;
  district: string;
  segment: 'marginal' | 'small' | 'medium' | 'large';
  crops: CropHolding[];
  createdAt: string;
}
