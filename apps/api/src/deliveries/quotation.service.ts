import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PackageSize, DeliveryPriority } from '../../generated/prisma/client';

/**
 * Isolated quotation service.
 * 
 * All pricing constants are defined here so the pricing strategy
 * can be changed later (e.g. from config/database) without
 * rewriting the delivery domain.
 */
@Injectable()
export class QuotationService {
  // Pricing constants (NGN)
  private readonly BASE_FARE = 300;
  private readonly PER_KM_RATE = 100;
  private readonly MIN_FARE = 500;
  private readonly FRAGILE_SURCHARGE = 200;
  private readonly EXPRESS_MULTIPLIER = 1.5;
  private readonly SIZE_MULTIPLIERS: Record<PackageSize, number> = {
    SMALL: 1.0,
    MEDIUM: 1.3,
    LARGE: 1.6,
  };

  constructor(private prisma: PrismaService) {}

  /**
   * Calculate delivery quotation based on distance and package parameters.
   * Uses PostGIS ST_Distance to compute geodesic distance between pickup and destination.
   */
  async calculate(params: {
    pickupAddressId: string;
    destinationAddressId: string;
    packageSize: PackageSize;
    priority: DeliveryPriority;
    fragile: boolean;
  }): Promise<{ amount: number; currency: string; distanceKm: number }> {
    // Get geodesic distance in meters between the two addresses
    const distanceResult = await this.prisma.$queryRaw<{ distance_m: number }[]>`
      SELECT ST_Distance(a.location, b.location) as distance_m
      FROM addresses a, addresses b
      WHERE a.id = ${params.pickupAddressId}::uuid
        AND b.id = ${params.destinationAddressId}::uuid
    `;

    if (!distanceResult || distanceResult.length === 0) {
      throw new Error('Unable to calculate distance between addresses');
    }

    const distanceKm = Number(distanceResult[0].distance_m) / 1000;

    // Calculate base amount
    let amount = this.BASE_FARE + (distanceKm * this.PER_KM_RATE);

    // Apply size multiplier
    amount *= this.SIZE_MULTIPLIERS[params.packageSize] || 1.0;

    // Apply express multiplier
    if (params.priority === 'EXPRESS') {
      amount *= this.EXPRESS_MULTIPLIER;
    }

    // Apply fragile surcharge
    if (params.fragile) {
      amount += this.FRAGILE_SURCHARGE;
    }

    // Enforce minimum fare
    amount = Math.max(amount, this.MIN_FARE);

    // Round to 2 decimal places
    amount = Math.round(amount * 100) / 100;

    return {
      amount,
      currency: 'NGN',
      distanceKm: Math.round(distanceKm * 100) / 100,
    };
  }
}
