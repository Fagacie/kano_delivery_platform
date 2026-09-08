import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { NotificationsService } from '../notifications/notifications.service';
import { NotificationType, OfferStatus, DeliveryStatus, RiderStatus } from '../../generated/prisma/client';
import { RealtimeService } from '../realtime/realtime.service';

@Injectable()
export class DeliveryMatchingService {
  private readonly logger = new Logger(DeliveryMatchingService.name);

  constructor(
    private prisma: PrismaService,
    private notificationsService: NotificationsService,
    private realtimeService: RealtimeService,
  ) {}

  /**
   * Transition delivery to SEARCHING_RIDER and kick off matching.
   */
  async initiateRiderSearch(deliveryId: string) {
    await this.prisma.delivery.update({
      where: { id: deliveryId },
      data: { status: DeliveryStatus.SEARCHING_RIDER },
    });

    this.logger.log(`Initiating rider search for delivery: ${deliveryId}`);
    
    this.realtimeService.emitDeliveryEvent(deliveryId, 'RIDER_SEARCH_STARTED', { deliveryId, status: 'SEARCHING_RIDER' });
    
    return this.matchNextRider(deliveryId);
  }

  /**
   * Find an eligible ONLINE rider and create an offer.
   */
  async matchNextRider(deliveryId: string) {
    const delivery = await this.prisma.delivery.findUnique({
      where: { id: deliveryId },
    });

    if (!delivery || delivery.status !== DeliveryStatus.SEARCHING_RIDER) {
      this.logger.warn(`Delivery ${deliveryId} is no longer searching for a rider.`);
      return;
    }

    // Find riders who have already rejected this delivery
    const existingOffers = await this.prisma.deliveryOffer.findMany({
      where: { deliveryId },
      select: { riderId: true },
    });
    const excludedRiderIds = existingOffers.map((o) => o.riderId);

    // Find eligible riders (ONLINE, no active deliveries, not excluded)
    // For simplicity, we just pick the first available one without active jobs.
    // An active job is defined as RIDER_ASSIGNED, PICKED_UP, IN_TRANSIT, ARRIVING_DESTINATION.
    
    const activeDeliveryStatuses = [
      DeliveryStatus.RIDER_ASSIGNED,
      DeliveryStatus.PICKED_UP,
      DeliveryStatus.IN_TRANSIT,
      DeliveryStatus.ARRIVING_DESTINATION
    ];

    const eligibleRiders = await this.prisma.riderProfile.findMany({
      where: {
        status: RiderStatus.ONLINE,
        id: { notIn: excludedRiderIds },
        user: { status: 'ACTIVE' },
        deliveries: {
          none: {
            status: { in: activeDeliveryStatuses },
          },
        },
      },
      take: 1, // Prioritize deterministic simplest choice for now
    });

    if (eligibleRiders.length === 0) {
      this.logger.warn(`No eligible riders found for delivery: ${deliveryId}. Retrying in 30 seconds...`);
      // Retry logic: In a real app, queue a delayed job. We'll use a simple timeout here.
      setTimeout(() => this.matchNextRider(deliveryId), 30000);
      return;
    }

    const selectedRider = eligibleRiders[0];
    const expiresAt = new Date(Date.now() + 60000); // 60 seconds from now

    const offer = await this.prisma.deliveryOffer.create({
      data: {
        deliveryId,
        riderId: selectedRider.id,
        status: OfferStatus.PENDING,
        expiresAt,
      },
    });

    this.logger.log(`Created offer ${offer.id} for rider ${selectedRider.id} (Delivery ${deliveryId})`);

    // Notify Rider
    await this.notificationsService.create({
      userId: selectedRider.userId,
      type: NotificationType.SYSTEM, // We can reuse SYSTEM or add NEW_OFFER
      title: 'New Delivery Offer',
      body: `You have a new delivery offer. Accept within 60 seconds.`,
      deliveryId: deliveryId,
      metadata: { offerId: offer.id },
    });

    // Schedule expiration check
    this.scheduleOfferExpiration(offer.id, 60000);
  }

  /**
   * After delay, check if offer is still pending, expire it, and rematch.
   */
  private scheduleOfferExpiration(offerId: string, delayMs: number) {
    setTimeout(async () => {
      try {
        await this.handleOfferExpiration(offerId);
      } catch (err) {
        this.logger.error(`Error handling expiration for offer ${offerId}`, err);
      }
    }, delayMs);
  }

  async handleOfferExpiration(offerId: string) {
    const offer = await this.prisma.deliveryOffer.findUnique({
      where: { id: offerId },
    });

    if (offer && offer.status === OfferStatus.PENDING) {
      this.logger.log(`Offer ${offerId} expired.`);
      
      // We must atomic transition to EXPIRED only if it's still PENDING
      const updatedOffer = await this.prisma.deliveryOffer.updateMany({
        where: { id: offerId, status: OfferStatus.PENDING },
        data: { status: OfferStatus.EXPIRED, respondedAt: new Date() },
      });

      if (updatedOffer.count > 0) {
        await this.matchNextRider(offer.deliveryId);
      }
    }
  }
}
