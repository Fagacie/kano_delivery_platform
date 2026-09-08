import { Injectable, NotFoundException, BadRequestException, ForbiddenException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

import { DeliveryMatchingService } from '../delivery-matching/delivery-matching.service';
import { RealtimeService } from '../realtime/realtime.service';

@Injectable()
export class RidersService {
  constructor(
    private prisma: PrismaService,
    private deliveryMatchingService: DeliveryMatchingService,
    private realtimeService: RealtimeService,
  ) {}

  async getProfile(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: {
        riderProfile: true,
      },
    });

    if (!user) {
      throw new NotFoundException('Rider not found');
    }

    if (!user.riderProfile) {
      throw new NotFoundException('Rider profile missing');
    }

    // Exclude sensitive information like passwordHash
    // eslint-disable-next-line @typescript-eslint/no-unused-vars
    const { passwordHash, ...safeUser } = user;

    return safeUser;
  }

  async updateAvailability(userId: string, status: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: { riderProfile: true },
    });

    if (!user || !user.riderProfile) {
      throw new NotFoundException('Rider profile missing');
    }

    const updatedProfile = await this.prisma.riderProfile.update({
      where: { userId },
      data: { status: status as any },
    });

    return updatedProfile;
  }

  async getOffers(userId: string) {
    const riderProfile = await this.prisma.riderProfile.findUnique({
      where: { userId },
    });
    if (!riderProfile) throw new NotFoundException('Rider profile missing');

    return this.prisma.deliveryOffer.findMany({
      where: { riderId: riderProfile.id, status: 'PENDING' },
      include: {
        delivery: {
          include: {
            pickupAddress: true,
            destinationAddress: true,
          }
        }
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async getOffer(userId: string, offerId: string) {
    const riderProfile = await this.prisma.riderProfile.findUnique({
      where: { userId },
    });
    if (!riderProfile) throw new NotFoundException('Rider profile missing');

    const offer = await this.prisma.deliveryOffer.findFirst({
      where: { id: offerId, riderId: riderProfile.id },
      include: {
        delivery: {
          include: {
            pickupAddress: true,
            destinationAddress: true,
          }
        }
      },
    });

    if (!offer) {
      throw new NotFoundException('Offer not found');
    }

    return offer;
  }

  async acceptOffer(userId: string, offerId: string) {
    const riderProfile = await this.prisma.riderProfile.findUnique({
      where: { userId },
    });
    if (!riderProfile) throw new NotFoundException('Rider profile missing');

    if (riderProfile.status !== 'ONLINE') {
      throw new BadRequestException('You must be ONLINE to accept offers');
    }

    return this.prisma.$transaction(async (tx) => {
      // 1. Lock the offer to prevent race conditions
      const offers = await tx.$queryRaw<any[]>`
        SELECT * FROM delivery_offers 
        WHERE id = ${offerId}::uuid AND "riderId" = ${riderProfile.id}::uuid
        FOR UPDATE
      `;
      if (!offers || offers.length === 0) {
        throw new NotFoundException('Offer not found');
      }
      const offer = offers[0];

      if (offer.status !== 'PENDING') {
        throw new BadRequestException(`Offer is no longer available (Status: ${offer.status})`);
      }

      if (new Date(offer.expiresAt) < new Date()) {
        throw new BadRequestException('Offer has expired');
      }

      // 2. Lock the delivery
      const deliveries = await tx.$queryRaw<any[]>`
        SELECT * FROM deliveries 
        WHERE id = ${offer.deliveryId}::uuid
        FOR UPDATE
      `;
      if (!deliveries || deliveries.length === 0) {
        throw new NotFoundException('Delivery not found');
      }
      const delivery = deliveries[0];

      if (delivery.status !== 'SEARCHING_RIDER') {
        throw new BadRequestException('Delivery is no longer available');
      }

      // 3. Update Delivery
      await tx.$executeRaw`
        UPDATE deliveries 
        SET "status" = 'RIDER_ASSIGNED'::"DeliveryStatus", 
            "riderId" = ${riderProfile.id}::uuid,
            "assignedAt" = NOW(),
            "updatedAt" = NOW() 
        WHERE id = ${delivery.id}::uuid
      `;

      // 4. Update the current Offer
      await tx.$executeRaw`
        UPDATE delivery_offers
        SET "status" = 'ACCEPTED'::"OfferStatus",
            "respondedAt" = NOW(),
            "updatedAt" = NOW()
        WHERE id = ${offer.id}::uuid
      `;

      // 5. Cancel other pending offers for this delivery
      await tx.$executeRaw`
        UPDATE delivery_offers
        SET "status" = 'CANCELLED'::"OfferStatus",
            "updatedAt" = NOW()
        WHERE "deliveryId" = ${delivery.id}::uuid AND id != ${offer.id}::uuid AND "status" = 'PENDING'::"OfferStatus"
      `;

      // 6. Create Notification for Customer
      await tx.$executeRaw`
        INSERT INTO notifications (
          "id", "userId", "type", "title", "body", "deliveryId", "createdAt", "updatedAt"
        ) VALUES (
          gen_random_uuid(),
          ${delivery.customerId}::uuid,
          'RIDER_ASSIGNED'::"NotificationType",
          'Rider Assigned',
          'A rider has been assigned to your delivery.',
          ${delivery.id}::uuid,
          NOW(),
          NOW()
        )
      `;

      this.realtimeService.emitDeliveryEvent(delivery.id, 'RIDER_ASSIGNED', { deliveryId: delivery.id, status: 'RIDER_ASSIGNED', riderId: riderProfile.id });

      return { success: true, message: 'Offer accepted successfully' };
    });
  }

  async rejectOffer(userId: string, offerId: string) {
    const riderProfile = await this.prisma.riderProfile.findUnique({
      where: { userId },
    });
    if (!riderProfile) throw new NotFoundException('Rider profile missing');

    const offer = await this.prisma.deliveryOffer.findFirst({
      where: { id: offerId, riderId: riderProfile.id },
    });

    if (!offer) {
      throw new NotFoundException('Offer not found');
    }

    if (offer.status !== 'PENDING') {
      throw new BadRequestException('Only pending offers can be rejected');
    }

    await this.prisma.deliveryOffer.update({
      where: { id: offerId },
      data: {
        status: 'REJECTED',
        respondedAt: new Date(),
      }
    });

    // Trigger a rematch immediately
    await this.deliveryMatchingService.matchNextRider(offer.deliveryId);
    
    return { success: true, message: 'Offer rejected' };
  }

  async updateLocation(userId: string, dto: { deliveryId: string; latitude: number; longitude: number; accuracyM?: number }) {
    const riderProfile = await this.prisma.riderProfile.findUnique({
      where: { userId },
    });
    if (!riderProfile) throw new NotFoundException('Rider profile missing');

    // Verify delivery
    const deliveries = await this.prisma.$queryRaw<any[]>`
      SELECT id, status FROM deliveries 
      WHERE id = ${dto.deliveryId}::uuid AND "riderId" = ${riderProfile.id}::uuid
      LIMIT 1
    `;
    
    if (!deliveries || deliveries.length === 0) {
      throw new ForbiddenException('Delivery not found or not assigned to you');
    }

    const delivery = deliveries[0];
    const activeStatuses = [
      'RIDER_ASSIGNED',
      'RIDER_ARRIVING_PICKUP',
      'PICKED_UP',
      'IN_TRANSIT',
      'ARRIVING_DESTINATION'
    ];

    if (!activeStatuses.includes(delivery.status)) {
      throw new BadRequestException('Delivery is not in an active tracking state');
    }

    // Insert Location Update with PostGIS
    const accuracy = dto.accuracyM ?? null;
    await this.prisma.$executeRaw`
      INSERT INTO rider_location_updates (
        "id", "riderId", "deliveryId", "location", "accuracyM", "recordedAt"
      ) VALUES (
        gen_random_uuid(),
        ${riderProfile.id}::uuid,
        ${delivery.id}::uuid,
        ST_SetSRID(ST_MakePoint(${dto.longitude}, ${dto.latitude}), 4326),
        ${accuracy},
        NOW()
      )
    `;

    this.realtimeService.emitLocationUpdate(delivery.id, {
      deliveryId: delivery.id,
      latitude: dto.latitude,
      longitude: dto.longitude,
      accuracyM: accuracy,
      recordedAt: new Date().toISOString(),
    });

    return { success: true };
  }

  async getActiveDelivery(userId: string) {
    const riderProfile = await this.prisma.riderProfile.findUnique({
      where: { userId },
    });
    if (!riderProfile) throw new NotFoundException('Rider profile missing');

    const activeStatuses = [
      'RIDER_ASSIGNED',
      'RIDER_ARRIVING_PICKUP',
      'PICKED_UP',
      'IN_TRANSIT',
      'ARRIVING_DESTINATION'
    ];

    const deliveries = await this.prisma.$queryRaw<any[]>`
      SELECT 
        d.*,
        json_build_object(
          'addressLine', pa."addressLine",
          'area', pa."area",
          'city', pa."city",
          'state', pa."state",
          'longitude', ST_X(pa.location::geometry),
          'latitude', ST_Y(pa.location::geometry)
        ) as "pickupAddress",
        json_build_object(
          'addressLine', da."addressLine",
          'area', da."area",
          'city', da."city",
          'state', da."state",
          'longitude', ST_X(da.location::geometry),
          'latitude', ST_Y(da.location::geometry)
        ) as "destinationAddress"
      FROM deliveries d
      LEFT JOIN addresses pa ON d."pickupAddressId" = pa.id
      LEFT JOIN addresses da ON d."destinationAddressId" = da.id
      WHERE d."riderId" = ${riderProfile.id}::uuid 
        AND d."status" = ANY(${activeStatuses}::"DeliveryStatus"[])
      ORDER BY d."updatedAt" DESC
      LIMIT 1
    `;

    if (!deliveries || deliveries.length === 0) {
      return null;
    }

    return deliveries[0];
  }

  private async _getDeliveryForExecution(tx: any, deliveryId: string, riderId: string) {
    const deliveries = await tx.$queryRaw<any[]>`
      SELECT * FROM deliveries 
      WHERE id = ${deliveryId}::uuid AND "riderId" = ${riderId}::uuid
      FOR UPDATE
    `;
    if (!deliveries || deliveries.length === 0) {
      throw new NotFoundException('Delivery not found or not assigned to you');
    }
    return deliveries[0];
  }

  async markArriving(userId: string, deliveryId: string) {
    const riderProfile = await this.prisma.riderProfile.findUnique({ where: { userId } });
    if (!riderProfile) throw new NotFoundException('Rider profile missing');

    return this.prisma.$transaction(async (tx) => {
      const delivery = await this._getDeliveryForExecution(tx, deliveryId, riderProfile.id);

      if (delivery.status !== 'RIDER_ASSIGNED') {
        throw new BadRequestException(`Invalid state transition from ${delivery.status}`);
      }

      await tx.$executeRaw`
        UPDATE deliveries 
        SET "status" = 'RIDER_ARRIVING_PICKUP'::"DeliveryStatus",
            "arrivingAt" = NOW(),
            "updatedAt" = NOW()
        WHERE id = ${delivery.id}::uuid
      `;

      await tx.$executeRaw`
        INSERT INTO notifications ("id", "userId", "type", "title", "body", "deliveryId", "createdAt", "updatedAt")
        VALUES (
          gen_random_uuid(),
          ${delivery.customerId}::uuid,
          'RIDER_ARRIVING'::"NotificationType",
          'Rider is arriving',
          'Your rider is on the way to the pickup location.',
          ${delivery.id}::uuid,
          NOW(),
          NOW()
        )
      `;

      this.realtimeService.emitDeliveryEvent(delivery.id, 'RIDER_ARRIVING', { deliveryId: delivery.id, status: 'RIDER_ARRIVING_PICKUP' });

      return { success: true, status: 'RIDER_ARRIVING_PICKUP' };
    });
  }

  async confirmPickup(userId: string, deliveryId: string) {
    const riderProfile = await this.prisma.riderProfile.findUnique({ where: { userId } });
    if (!riderProfile) throw new NotFoundException('Rider profile missing');

    return this.prisma.$transaction(async (tx) => {
      const delivery = await this._getDeliveryForExecution(tx, deliveryId, riderProfile.id);

      if (delivery.status !== 'RIDER_ARRIVING_PICKUP' && delivery.status !== 'RIDER_ASSIGNED') {
        throw new BadRequestException(`Invalid state transition from ${delivery.status}`);
      }

      await tx.$executeRaw`
        UPDATE deliveries 
        SET "status" = 'PICKED_UP'::"DeliveryStatus",
            "pickedUpAt" = NOW(),
            "updatedAt" = NOW()
        WHERE id = ${delivery.id}::uuid
      `;

      await tx.$executeRaw`
        INSERT INTO notifications ("id", "userId", "type", "title", "body", "deliveryId", "createdAt", "updatedAt")
        VALUES (
          gen_random_uuid(),
          ${delivery.customerId}::uuid,
          'PACKAGE_PICKED_UP'::"NotificationType",
          'Package picked up',
          'Your package has been picked up by the rider.',
          ${delivery.id}::uuid,
          NOW(),
          NOW()
        )
      `;

      this.realtimeService.emitDeliveryEvent(delivery.id, 'DELIVERY_PICKED_UP', { deliveryId: delivery.id, status: 'PICKED_UP' });

      return { success: true, status: 'PICKED_UP' };
    });
  }

  async startDelivery(userId: string, deliveryId: string) {
    const riderProfile = await this.prisma.riderProfile.findUnique({ where: { userId } });
    if (!riderProfile) throw new NotFoundException('Rider profile missing');

    return this.prisma.$transaction(async (tx) => {
      const delivery = await this._getDeliveryForExecution(tx, deliveryId, riderProfile.id);

      if (delivery.status !== 'PICKED_UP') {
        throw new BadRequestException(`Invalid state transition from ${delivery.status}`);
      }

      await tx.$executeRaw`
        UPDATE deliveries 
        SET "status" = 'IN_TRANSIT'::"DeliveryStatus",
            "inTransitAt" = NOW(),
            "updatedAt" = NOW()
        WHERE id = ${delivery.id}::uuid
      `;

      await tx.$executeRaw`
        INSERT INTO notifications ("id", "userId", "type", "title", "body", "deliveryId", "createdAt", "updatedAt")
        VALUES (
          gen_random_uuid(),
          ${delivery.customerId}::uuid,
          'DELIVERY_IN_TRANSIT'::"NotificationType",
          'Delivery in transit',
          'Your package is now in transit to the destination.',
          ${delivery.id}::uuid,
          NOW(),
          NOW()
        )
      `;

      this.realtimeService.emitDeliveryEvent(delivery.id, 'DELIVERY_IN_TRANSIT', { deliveryId: delivery.id, status: 'IN_TRANSIT' });

      return { success: true, status: 'IN_TRANSIT' };
    });
  }

  async completeDelivery(userId: string, deliveryId: string) {
    const riderProfile = await this.prisma.riderProfile.findUnique({ where: { userId } });
    if (!riderProfile) throw new NotFoundException('Rider profile missing');

    return this.prisma.$transaction(async (tx) => {
      const delivery = await this._getDeliveryForExecution(tx, deliveryId, riderProfile.id);

      if (delivery.status !== 'IN_TRANSIT' && delivery.status !== 'ARRIVING_DESTINATION') {
        throw new BadRequestException(`Invalid state transition from ${delivery.status}`);
      }

      await tx.$executeRaw`
        UPDATE deliveries 
        SET "status" = 'DELIVERED'::"DeliveryStatus",
            "deliveredAt" = NOW(),
            "updatedAt" = NOW()
        WHERE id = ${delivery.id}::uuid
      `;

      await tx.$executeRaw`
        INSERT INTO notifications ("id", "userId", "type", "title", "body", "deliveryId", "createdAt", "updatedAt")
        VALUES (
          gen_random_uuid(),
          ${delivery.customerId}::uuid,
          'DELIVERY_COMPLETED'::"NotificationType",
          'Delivery completed',
          'Your package has been successfully delivered.',
          ${delivery.id}::uuid,
          NOW(),
          NOW()
        )
      `;

      this.realtimeService.emitDeliveryEvent(delivery.id, 'DELIVERY_DELIVERED', { deliveryId: delivery.id, status: 'DELIVERED' });

      // Trigger matching/business logic for next status, although it is terminal here
      return { success: true, status: 'DELIVERED' };
    });
  }
}
