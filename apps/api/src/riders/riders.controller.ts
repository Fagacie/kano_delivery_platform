import { Controller, Get, Patch, Post, Body, Param, UseGuards } from '@nestjs/common';
import { UpdateAvailabilityDto, UpdateLocationDto } from './dto/riders.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { UserRole } from '../../generated/prisma/client';
import { RidersService } from './riders.service';

@Controller('riders')
@UseGuards(JwtAuthGuard, RolesGuard)
export class RidersController {
  constructor(private readonly ridersService: RidersService) {}

  @Get('me')
  @Roles(UserRole.RIDER)
  async getMyProfile(@CurrentUser('id') userId: string) {
    const data = await this.ridersService.getProfile(userId);
    return {
      success: true,
      data,
    };
  }

  @Get('me/availability')
  @Roles(UserRole.RIDER)
  async getAvailability(@CurrentUser('id') userId: string) {
    const data = await this.ridersService.getProfile(userId);
    return {
      success: true,
      data: { status: data.riderProfile!.status },
    };
  }

  @Patch('me/availability')
  @Roles(UserRole.RIDER)
  async updateAvailability(
    @CurrentUser('id') userId: string,
    @Body() updateAvailabilityDto: UpdateAvailabilityDto,
  ) {
    const data = await this.ridersService.updateAvailability(userId, updateAvailabilityDto.status);
    return {
      success: true,
      data,
    };
  }

  @Get('me/offers')
  @Roles(UserRole.RIDER)
  async getOffers(@CurrentUser('id') userId: string) {
    const data = await this.ridersService.getOffers(userId);
    return { success: true, data };
  }

  @Get('me/offers/:id')
  @Roles(UserRole.RIDER)
  async getOffer(@CurrentUser('id') userId: string, @Param('id') id: string) {
    const data = await this.ridersService.getOffer(userId, id);
    return { success: true, data };
  }

  @Post('me/offers/:id/accept')
  @Roles(UserRole.RIDER)
  async acceptOffer(@CurrentUser('id') userId: string, @Param('id') id: string) {
    return this.ridersService.acceptOffer(userId, id);
  }

  @Post('me/offers/:id/reject')
  @Roles(UserRole.RIDER)
  async rejectOffer(@CurrentUser('id') userId: string, @Param('id') id: string) {
    const result = await this.ridersService.rejectOffer(userId, id);
    // Ideally we would trigger a re-match here immediately
    return result;
  }

  @Post('me/location')
  @Roles(UserRole.RIDER)
  async updateLocation(
    @CurrentUser('id') userId: string,
    @Body() updateLocationDto: UpdateLocationDto,
  ) {
    return this.ridersService.updateLocation(userId, updateLocationDto);
  }

  @Get('me/deliveries/active')
  @Roles(UserRole.RIDER)
  async getActiveDelivery(@CurrentUser('id') userId: string) {
    const data = await this.ridersService.getActiveDelivery(userId);
    return { success: true, data };
  }

  @Post('me/deliveries/:id/arriving')
  @Roles(UserRole.RIDER)
  async markArriving(@CurrentUser('id') userId: string, @Param('id') deliveryId: string) {
    const data = await this.ridersService.markArriving(userId, deliveryId);
    return { success: true, data };
  }

  @Post('me/deliveries/:id/pickup')
  @Roles(UserRole.RIDER)
  async confirmPickup(@CurrentUser('id') userId: string, @Param('id') deliveryId: string) {
    const data = await this.ridersService.confirmPickup(userId, deliveryId);
    return { success: true, data };
  }

  @Post('me/deliveries/:id/start')
  @Roles(UserRole.RIDER)
  async startDelivery(@CurrentUser('id') userId: string, @Param('id') deliveryId: string) {
    const data = await this.ridersService.startDelivery(userId, deliveryId);
    return { success: true, data };
  }

  @Post('me/deliveries/:id/complete')
  @Roles(UserRole.RIDER)
  async completeDelivery(@CurrentUser('id') userId: string, @Param('id') deliveryId: string) {
    const data = await this.ridersService.completeDelivery(userId, deliveryId);
    return { success: true, data };
  }
}
