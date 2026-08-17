import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { NotificationType } from '../../generated/prisma/client';

@Injectable()
export class NotificationsService {
  constructor(private prisma: PrismaService) {}

  async create(data: {
    userId: string;
    type: NotificationType;
    title: string;
    body: string;
    deliveryId?: string;
    metadata?: any;
  }) {
    return this.prisma.notification.create({
      data: {
        userId: data.userId,
        type: data.type,
        title: data.title,
        body: data.body,
        deliveryId: data.deliveryId,
        metadata: data.metadata ?? undefined,
      },
    });
  }

  async findAllForCustomer(customerId: string) {
    return this.prisma.notification.findMany({
      where: { userId: customerId },
      orderBy: { createdAt: 'desc' },
    });
  }

  async getUnreadCount(customerId: string) {
    const count = await this.prisma.notification.count({
      where: {
        userId: customerId,
        isRead: false,
      },
    });
    return { count };
  }

  async markAsRead(id: string, customerId: string) {
    const notification = await this.prisma.notification.findUnique({
      where: { id },
    });

    if (!notification || notification.userId !== customerId) {
      throw new NotFoundException('Notification not found');
    }

    return this.prisma.notification.update({
      where: { id },
      data: { isRead: true },
    });
  }

  async markAllAsRead(customerId: string) {
    const result = await this.prisma.notification.updateMany({
      where: {
        userId: customerId,
        isRead: false,
      },
      data: { isRead: true },
    });
    return { count: result.count };
  }
}
