import * as signalR from '@microsoft/signalr';
import { api } from './api.service';

class SignalRService {
  private connection: signalR.HubConnection | null = null;

  async start(): Promise<void> {
    if (this.connection) {
      return;
    }

    const hubUrl = `${api.getBaseUrl()}/hubs/chat`;
    this.connection = new signalR.HubConnectionBuilder()
      .withUrl(hubUrl, {
        withCredentials: true, // Uses HttpOnly ropvatika_access cookie via same-origin BFF
      })
      .withAutomaticReconnect()
      .configureLogging(signalR.LogLevel.Warning)
      .build();

    try {
      await this.connection.start();
    } catch (err) {
      console.error('SignalR connection error:', err);
      this.connection = null;
    }
  }

  onReceiveMessage(callback: (msg: any) => void) {
    this.connection?.on('ReceiveMessage', callback);
  }

  onIncomingCall(callback: (call: any) => void) {
    this.connection?.on('IncomingCall', callback);
  }

  onCallAnswered(callback: (callId: string, answerSdp: string) => void) {
    this.connection?.on('CallAnswered', callback);
  }

  onIceCandidate(callback: (callId: string, senderId: string, candidate: string) => void) {
    this.connection?.on('IceCandidateReceived', callback);
  }

  onCallEnded(callback: (callId: string, reason: string, duration: number) => void) {
    this.connection?.on('CallEnded', callback);
  }

  async stop(): Promise<void> {
    await this.connection?.stop();
    this.connection = null;
  }
}

export const signalRService = new SignalRService();
