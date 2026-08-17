import { Controller, Get, Post, Patch, Body, Param, UseGuards } from '@nestjs/common';
import { DeliveriesService } from './deliveries.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { CreateDeliveryDto } from './dto/delivery.dto';

@Controller('deliveries')
@UseGuards(JwtAuthGuard)
export class DeliveriesController {
  constructor(private readonly deliveriesService: DeliveriesService) {}

  @Post()
  async create(
    @CurrentUser('id') customerId: string,
    @Body() createDto: CreateDeliveryDto,
  ) {
    const delivery = await this.deliveriesService.create(customerId, createDto);
    return {
      success: true,
      data: delivery,
    };
  }

  @Get()
  async findAll(@CurrentUser('id') customerId: string) {
    const deliveries = await this.deliveriesService.findAllForCustomer(customerId);
    return {
      success: true,
      data: deliveries,
    };
  }

  @Get(':id')
  async findOne(
    @Param('id') id: string,
    @CurrentUser('id') customerId: string,
  ) {
    const delivery = await this.deliveriesService.findOneForCustomer(id, customerId);
    return {
      success: true,
      data: delivery,
    };
  }
  @Patch(':id/cancel')
  async cancel(
    @Param('id') id: string,
    @CurrentUser('id') customerId: string,
  ) {
    const delivery = await this.deliveriesService.cancel(id, customerId);
    return {
      success: true,
      data: delivery,
    };
  }

  @Get(':id/tracking')
  async getTracking(
    @Param('id') id: string,
    @CurrentUser('id') customerId: string,
  ) {
    const tracking = await this.deliveriesService.getTracking(id, customerId);
    return {
      success: true,
      data: tracking,
    };
  }
}
