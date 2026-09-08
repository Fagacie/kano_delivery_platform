import { Injectable, NotFoundException, ForbiddenException, BadRequestException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { QuotationService } from './quotation.service';
import { CreateDeliveryDto } from './dto/delivery.dto';
import { NotificationsService } from '../notifications/notifications.service';
import { NotificationType } from '../../generated/prisma/client';

import { DeliveryMatchingService } from '../delivery-matching/delivery-matching.service';
import { RealtimeService } from '../realtime/realtime.service';

@Injectable()
export class DeliveriesService {
  constructor(
    private prisma: PrismaService,
    private quotationService: QuotationService,
    private notificationsService: NotificationsService,
    private deliveryMatchingService: DeliveryMatchingService,
    private realtimeService: RealtimeService,
  ) {}

  /**
   * Create a delivery for the authenticated customer.
   * 1. Validates address ownership
   * 2. Calculates quotation
   * 3. Creates delivery row
   * 4. Snapshots addresses into delivery_locations
   */
  async create(customerId: string, dto: CreateDeliveryDto) {
    // 1. Verify pickup address belongs to the customer
    const pickupAddresses = await this.prisma.$queryRaw<any[]>`
      SELECT "id", "addressLine", "area", "city", "state",
        ST_X(location::geometry) as longitude,
        ST_Y(location::geometry) as latitude,
        "instructions"
      FROM addresses
      WHERE "id" = ${dto.pickupAddressId}::uuid AND "userId" = ${customerId}::uuid
    `;
    if (!pickupAddresses || pickupAddresses.length === 0) {
      throw new NotFoundException('Pickup address not found or does not belong to you');
    }
    const pickup = pickupAddresses[0];

    // 2. Verify destination address belongs to the customer
    const destAddresses = await this.prisma.$queryRaw<any[]>`
      SELECT "id", "addressLine", "area", "city", "state",
        ST_X(location::geometry) as longitude,
        ST_Y(location::geometry) as latitude,
        "instructions"
      FROM addresses
      WHERE "id" = ${dto.destinationAddressId}::uuid AND "userId" = ${customerId}::uuid
    `;
    if (!destAddresses || destAddresses.length === 0) {
      throw new NotFoundException('Destination address not found or does not belong to you');
    }
    const dest = destAddresses[0];

    // 3. Calculate quotation
    const quotation = await this.quotationService.calculate({
      pickupAddressId: dto.pickupAddressId,
      destinationAddressId: dto.destinationAddressId,
      packageSize: dto.packageSize,
      priority: dto.priority || 'STANDARD',
      fragile: dto.fragile || false,
    });

    // 4. Create delivery
    const priority = dto.priority || 'STANDARD';
    const fragile = dto.fragile || false;
    const packageWeightKg = dto.packageWeightKg || null;
    const packageValue = dto.packageValue || null;
    const packageCategory = dto.packageCategory || null;

    const [delivery] = await this.prisma.$queryRaw<any[]>`
      INSERT INTO deliveries (
        "id", "customerId", "pickupAddressId", "destinationAddressId",
        "status", "priority",
        "packageDescription", "packageCategory", "packageSize",
        "packageWeightKg", "packageValue", "fragile",
        "quotedAmount", "currency",
        "updatedAt"
      ) VALUES (
        gen_random_uuid(),
        ${customerId}::uuid,
        ${dto.pickupAddressId}::uuid,
        ${dto.destinationAddressId}::uuid,
        'QUOTED',
        ${priority}::"DeliveryPriority",
        ${dto.packageDescription},
        ${packageCategory},
        ${dto.packageSize}::"PackageSize",
        ${packageWeightKg},
        ${packageValue},
        ${fragile},
        ${quotation.amount},
        ${quotation.currency},
        NOW()
      )
      RETURNING *
    `;

    // 5. Snapshot addresses into delivery_locations
    await this.prisma.$executeRaw`
      INSERT INTO delivery_locations (
        "id", "deliveryId", "type", "addressLine", "area", "city", "state",
        "location", "instructions"
      ) VALUES (
        gen_random_uuid(),
        ${delivery.id}::uuid,
        'PICKUP'::"LocationType",
        ${pickup.addressLine},
        ${pickup.area || ''},
        ${pickup.city},
        ${pickup.state},
        ST_SetSRID(ST_MakePoint(${pickup.longitude}, ${pickup.latitude}), 4326),
        ${pickup.instructions || null}
      )
    `;

    await this.prisma.$executeRaw`
      INSERT INTO delivery_locations (
        "id", "deliveryId", "type", "addressLine", "area", "city", "state",
        "location", "instructions"
      ) VALUES (
        gen_random_uuid(),
        ${delivery.id}::uuid,
        'DESTINATION'::"LocationType",
        ${dest.addressLine},
        ${dest.area || ''},
        ${dest.city},
        ${dest.state},
        ST_SetSRID(ST_MakePoint(${dest.longitude}, ${dest.latitude}), 4326),
        ${dest.instructions || null}
      )
    `;

    // Return the complete delivery with location snapshots
    const result = await this.findOneForCustomer(delivery.id, customerId);

    // 6. Dispatch Notification
    await this.notificationsService.create({
      userId: customerId,
      type: NotificationType.DELIVERY_CREATED,
      title: 'Delivery Requested',
      body: `Your delivery request for ${dto.packageDescription} has been created.`,
      deliveryId: delivery.id,
      metadata: { priority, fragile },
    });

    return result;
  }

  /**
   * Get all deliveries for the authenticated customer.
   */
  async findAllForCustomer(customerId: string) {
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
      WHERE d."customerId" = ${customerId}::uuid
      ORDER BY d."createdAt" DESC
    `;
    return deliveries;
  }

  /**
   * Get a single delivery for the authenticated customer with ownership enforcement.
   */
  async findOneForCustomer(deliveryId: string, customerId: string) {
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
        ) as "destinationAddress",
        CASE WHEN r.id IS NOT NULL THEN
          json_build_object(
            'id', r.id,
            'firstName', ru."firstName",
            'lastName', ru."lastName",
            'vehicleType', r."vehicleType",
            'rating', r.rating
          )
        ELSE NULL END as "rider"
      FROM deliveries d
      LEFT JOIN addresses pa ON d."pickupAddressId" = pa.id
      LEFT JOIN addresses da ON d."destinationAddressId" = da.id
      LEFT JOIN rider_profiles r ON d."riderId" = r.id
      LEFT JOIN users ru ON r."userId" = ru.id
      WHERE d.id = ${deliveryId}::uuid AND d."customerId" = ${customerId}::uuid
      LIMIT 1
    `;

    if (!deliveries || deliveries.length === 0) {
      throw new NotFoundException('Delivery not found');
    }

    return deliveries[0];
  }
  /**
   * Centralized method to transition delivery status.
   */
  async transitionDeliveryStatus(deliveryId: string, customerId: string | null, newStatus: string) {
    const deliveries = await this.prisma.$queryRaw<any[]>`SELECT * FROM deliveries WHERE id = ${deliveryId}::uuid LIMIT 1`;
    if (!deliveries || deliveries.length === 0) {
      throw new NotFoundException('Delivery not found');
    }
    const delivery = deliveries[0];

    if (customerId && delivery.customerId !== customerId) {
      throw new ForbiddenException('You do not have access to this delivery');
    }

    const currentStatus = delivery.status;

    // Define valid transitions
    const validTransitions: Record<string, string[]> = {
      'DRAFT': ['QUOTED', 'CANCELLED'],
      'QUOTED': ['CONFIRMED', 'CANCELLED'],
      'CONFIRMED': ['SEARCHING_RIDER', 'CANCELLED'],
      'SEARCHING_RIDER': ['RIDER_ASSIGNED', 'CANCELLED'],
      'RIDER_ASSIGNED': ['PICKED_UP', 'CANCELLED'],
      'PICKED_UP': ['IN_TRANSIT'],
      'IN_TRANSIT': ['ARRIVING_DESTINATION', 'DELIVERED'],
      'ARRIVING_DESTINATION': ['DELIVERED'],
      'DELIVERED': [],
      'CANCELLED': [],
      'FAILED': [],
    };

    const allowedNext = validTransitions[currentStatus] || [];
    if (!allowedNext.includes(newStatus)) {
      throw new BadRequestException(`Cannot transition delivery from ${currentStatus} to ${newStatus}`);
    }

    if (newStatus === 'CONFIRMED') {
      await this.prisma.$executeRaw`UPDATE deliveries SET "status" = ${newStatus}::"DeliveryStatus", "confirmedAt" = NOW(), "updatedAt" = NOW() WHERE id = ${deliveryId}::uuid`;
      this.realtimeService.emitDeliveryEvent(deliveryId, 'DELIVERY_CONFIRMED', { deliveryId, status: newStatus });
    } else if (newStatus === 'PICKED_UP') {
      await this.prisma.$executeRaw`UPDATE deliveries SET "status" = ${newStatus}::"DeliveryStatus", "pickedUpAt" = NOW(), "updatedAt" = NOW() WHERE id = ${deliveryId}::uuid`;
    } else if (newStatus === 'DELIVERED') {
      await this.prisma.$executeRaw`UPDATE deliveries SET "status" = ${newStatus}::"DeliveryStatus", "deliveredAt" = NOW(), "updatedAt" = NOW() WHERE id = ${deliveryId}::uuid`;
    } else if (newStatus === 'CANCELLED') {
      await this.prisma.$executeRaw`UPDATE deliveries SET "status" = ${newStatus}::"DeliveryStatus", "cancelledAt" = NOW(), "updatedAt" = NOW() WHERE id = ${deliveryId}::uuid`;
      this.realtimeService.emitDeliveryEvent(deliveryId, 'DELIVERY_CANCELLED', { deliveryId, status: newStatus });
      if (customerId) {
        await this.notificationsService.create({
          userId: customerId,
          type: NotificationType.DELIVERY_CANCELLED,
          title: 'Delivery Cancelled',
          body: 'Your delivery has been cancelled.',
          deliveryId: deliveryId,
        });
      }
    } else {
      await this.prisma.$executeRaw`UPDATE deliveries SET "status" = ${newStatus}::"DeliveryStatus", "updatedAt" = NOW() WHERE id = ${deliveryId}::uuid`;
    }

    if (customerId) {
      return this.findOneForCustomer(deliveryId, customerId);
    }
    return delivery;
  }

  /**
   * Cancel a delivery.
   * Only allowed if the delivery belongs to the customer and is in a cancellable state.
   */
  async cancel(deliveryId: string, customerId: string) {
    return this.transitionDeliveryStatus(deliveryId, customerId, 'CANCELLED');
  }

  /**
   * Get the latest tracking location for an active delivery.
   */
  async getTracking(deliveryId: string, customerId: string) {
    // 1. Verify ownership
    await this.findOneForCustomer(deliveryId, customerId);

    // 2. Fetch the latest rider location update
    const locations = await this.prisma.$queryRaw<any[]>`
      SELECT 
        id,
        "riderId",
        "deliveryId",
        ST_X(location::geometry) as longitude,
        ST_Y(location::geometry) as latitude,
        "accuracyM",
        "recordedAt"
      FROM rider_location_updates
      WHERE "deliveryId" = ${deliveryId}::uuid
      ORDER BY "recordedAt" DESC
      LIMIT 1
    `;

    if (!locations || locations.length === 0) {
      return null;
    }

    return locations[0];
  }

  /**
   * Mark a delivery as CONFIRMED upon successful payment.
   */
  async markAsConfirmed(deliveryId: string) {
    // Determine customer ownership inside transitionDeliveryStatus if needed,
    // but here we trust the backend call.
    await this.transitionDeliveryStatus(deliveryId, null, 'CONFIRMED');
    
    // Immediately start searching for a rider
    await this.deliveryMatchingService.initiateRiderSearch(deliveryId);
  }
}
