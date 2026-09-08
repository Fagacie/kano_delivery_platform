import { Module } from '@nestjs/common';
import { RidersController } from './riders.controller';
import { RidersService } from './riders.service';
import { PrismaModule } from '../prisma/prisma.module';
import { DeliveryMatchingModule } from '../delivery-matching/delivery-matching.module';

@Module({
  imports: [PrismaModule, DeliveryMatchingModule],
  controllers: [RidersController],
  providers: [RidersService],
  exports: [RidersService],
})
export class RidersModule {}
