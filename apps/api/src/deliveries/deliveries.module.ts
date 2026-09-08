import { Module } from '@nestjs/common';
import { DeliveriesService } from './deliveries.service';
import { DeliveriesController } from './deliveries.controller';
import { QuotationService } from './quotation.service';
import { PrismaModule } from '../prisma/prisma.module';
import { NotificationsModule } from '../notifications/notifications.module';
import { DeliveryMatchingModule } from '../delivery-matching/delivery-matching.module';

@Module({
  imports: [PrismaModule, NotificationsModule, DeliveryMatchingModule],
  controllers: [DeliveriesController],
  providers: [DeliveriesService, QuotationService],
  exports: [DeliveriesService],
})
export class DeliveriesModule {}
