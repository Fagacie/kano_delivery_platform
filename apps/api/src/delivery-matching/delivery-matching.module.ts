import { Module } from '@nestjs/common';
import { DeliveryMatchingService } from './delivery-matching.service';
import { NotificationsModule } from '../notifications/notifications.module';
import { PrismaModule } from '../prisma/prisma.module';

@Module({
  imports: [PrismaModule, NotificationsModule],
  providers: [DeliveryMatchingService],
  exports: [DeliveryMatchingService],
})
export class DeliveryMatchingModule {}
