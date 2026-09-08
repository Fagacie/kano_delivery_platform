import { Injectable, ConflictException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { Prisma, User, UserRole } from '../../generated/prisma/client';
import * as bcrypt from 'bcrypt';

@Injectable()
export class UsersService {
  constructor(private prisma: PrismaService) {}

  async findByPhone(phone: string): Promise<User | null> {
    return this.prisma.user.findUnique({
      where: { phone },
    });
  }

  async findById(id: string): Promise<User | null> {
    return this.prisma.user.findUnique({
      where: { id },
    });
  }

  async create(data: {
    phone: string;
    email?: string;
    passwordHash: string;
    firstName: string;
    lastName: string;
    role: UserRole;
  }): Promise<User> {
    const existing = await this.findByPhone(data.phone);
    if (existing) {
      throw new ConflictException('User with this phone number already exists');
    }

    return this.prisma.user.create({
      data: {
        ...data,
        riderProfile: data.role === 'RIDER' ? {
          create: {
            vehicleType: 'MOTORCYCLE',
          }
        } : undefined,
      },
    });
  }

  async update(id: string, data: Prisma.UserUpdateInput): Promise<User> {
    return this.prisma.user.update({
      where: { id },
      data,
    });
  }
}
