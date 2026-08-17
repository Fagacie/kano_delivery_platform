import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateAddressDto, UpdateAddressDto } from './dto/address.dto';

@Injectable()
export class AddressesService {
  constructor(private prisma: PrismaService) {}

  async findAllForUser(userId: string) {
    const addresses = await this.prisma.$queryRaw<any[]>`
      SELECT 
        "id", "userId", "label", "addressLine", "area", "city", "state", 
        ST_X(location::geometry) as longitude, 
        ST_Y(location::geometry) as latitude, 
        "instructions", "createdAt", "updatedAt"
      FROM addresses
      WHERE "userId" = ${userId}::uuid
      ORDER BY "createdAt" DESC
    `;
    return addresses;
  }

  async findOne(id: string, userId: string) {
    const addresses = await this.prisma.$queryRaw<any[]>`
      SELECT 
        "id", "userId", "label", "addressLine", "area", "city", "state", 
        ST_X(location::geometry) as longitude, 
        ST_Y(location::geometry) as latitude, 
        "instructions", "createdAt", "updatedAt"
      FROM addresses
      WHERE "id" = ${id}::uuid AND "userId" = ${userId}::uuid
      LIMIT 1
    `;
    
    if (!addresses || addresses.length === 0) {
      throw new NotFoundException('Address not found');
    }
    
    return addresses[0];
  }

  async create(userId: string, data: CreateAddressDto) {
    const [address] = await this.prisma.$queryRaw<any[]>`
      INSERT INTO addresses (
        "id", "userId", "label", "addressLine", "area", "city", "state", "location", "instructions", "updatedAt"
      ) VALUES (
        gen_random_uuid(), 
        ${userId}::uuid, 
        ${data.label || null}, 
        ${data.addressLine}, 
        ${data.area || null}, 
        ${data.city}, 
        ${data.state}, 
        ST_SetSRID(ST_MakePoint(${data.longitude}, ${data.latitude}), 4326), 
        ${data.instructions || null}, 
        NOW()
      )
      RETURNING 
        "id", "userId", "label", "addressLine", "area", "city", "state", 
        ST_X(location::geometry) as longitude, 
        ST_Y(location::geometry) as latitude, 
        "instructions", "createdAt", "updatedAt"
    `;
    return address;
  }

  async update(id: string, userId: string, data: UpdateAddressDto) {
    // Verify existence and ownership
    await this.findOne(id, userId);

    // Dynamic update builder for raw query
    // In PostgreSQL, COALESCE won't work well if we want to explicitly set to NULL, 
    // but in this app update only updates provided fields.
    const current = await this.findOne(id, userId);
    
    const label = data.label !== undefined ? data.label : current.label;
    const addressLine = data.addressLine !== undefined ? data.addressLine : current.addressLine;
    const area = data.area !== undefined ? data.area : current.area;
    const city = data.city !== undefined ? data.city : current.city;
    const state = data.state !== undefined ? data.state : current.state;
    const instructions = data.instructions !== undefined ? data.instructions : current.instructions;
    
    const longitude = data.longitude !== undefined ? data.longitude : current.longitude;
    const latitude = data.latitude !== undefined ? data.latitude : current.latitude;

    const [updatedAddress] = await this.prisma.$queryRaw<any[]>`
      UPDATE addresses
      SET 
        "label" = ${label},
        "addressLine" = ${addressLine},
        "area" = ${area},
        "city" = ${city},
        "state" = ${state},
        "instructions" = ${instructions},
        "location" = ST_SetSRID(ST_MakePoint(${longitude}, ${latitude}), 4326),
        "updatedAt" = NOW()
      WHERE "id" = ${id}::uuid AND "userId" = ${userId}::uuid
      RETURNING 
        "id", "userId", "label", "addressLine", "area", "city", "state", 
        ST_X(location::geometry) as longitude, 
        ST_Y(location::geometry) as latitude, 
        "instructions", "createdAt", "updatedAt"
    `;
    
    return updatedAddress;
  }

  async remove(id: string, userId: string) {
    // Verify existence and ownership
    await this.findOne(id, userId);

    await this.prisma.$executeRaw`
      DELETE FROM addresses
      WHERE "id" = ${id}::uuid AND "userId" = ${userId}::uuid
    `;
    return { success: true };
  }
}
