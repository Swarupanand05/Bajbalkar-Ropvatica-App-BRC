export interface AiPreSuggestion {
  suggestedDisease?: string;
  confidenceScore?: number;
  candidateTreatments: string[];
}

export interface AdvisoryPrescription {
  diagnosis: string;
  chemicalTreatment: string;
  bioAlternative: string;
  dosage: string;
  applicationTiming: string;
  precautions: string;
  followUpDays: number;
  prescriptionImageKey?: string;
  prescriptionImageUrl?: string;
  prescribedAt: string;
}

export interface AdvisoryTicket {
  id: string;
  ticketNumber: string;
  farmerId: string;
  cropName: string;
  cropVariety?: string;
  title: string;
  description: string;
  severity: 'Low' | 'Medium' | 'High' | 'Critical';
  status: 'Open' | 'Assigned' | 'InProgress' | 'Resolved' | 'Closed';
  assignedConsultantId?: string;
  aiSuggestion?: AiPreSuggestion;
  prescription?: AdvisoryPrescription;
  rating?: number;
  ratingComment?: string;
  attachments?: Array<{
    storageKey: string;
    type: string;
  }>;
  createdAt: string;
}
