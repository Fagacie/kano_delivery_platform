import { Injectable } from '@nestjs/common';
import { RealtimeGateway } from './realtime.gateway';

@Injectable()
export class RealtimeService {
  // A simple throttle cache: deliveryId -> timestamp of last broadcast
  private lastLocationBroadcasts: Map<string, number> = new Map();

  constructor(private readonly gateway: RealtimeGateway) {}

  /**
   * Emits an event to a specific delivery room.
   */
  emitDeliveryEvent(deliveryId: string, event: string, payload: any) {
    this.gateway.server.to(`delivery:${deliveryId}`).emit(event, payload);
  }

  /**
   * Emits location updates, throttling them to max 1 event every 3 seconds per delivery.
   */
  emitLocationUpdate(deliveryId: string, payload: any) {
    const now = Date.now();
    const lastBroadcast = this.lastLocationBroadcasts.get(deliveryId) || 0;

    // 3 seconds minimum interval
    if (now - lastBroadcast > 3000) {
      this.lastLocationBroadcasts.set(deliveryId, now);
      this.emitDeliveryEvent(deliveryId, 'RIDER_LOCATION_UPDATED', payload);
    }
  }
}
