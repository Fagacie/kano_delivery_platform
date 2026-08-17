import { Controller, Get, Post, Put, Delete, Body, Param, UseGuards } from '@nestjs/common';
import { AddressesService } from './addresses.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { CreateAddressDto, UpdateAddressDto } from './dto/address.dto';

@Controller('addresses')
@UseGuards(JwtAuthGuard)
export class AddressesController {
  constructor(private readonly addressesService: AddressesService) {}

  @Get()
  async findAll(@CurrentUser('id') userId: string) {
    const addresses = await this.addressesService.findAllForUser(userId);
    return {
      success: true,
      data: addresses,
    };
  }

  @Get(':id')
  async findOne(@Param('id') id: string, @CurrentUser('id') userId: string) {
    const address = await this.addressesService.findOne(id, userId);
    return {
      success: true,
      data: address,
    };
  }

  @Post()
  async create(
    @CurrentUser('id') userId: string,
    @Body() createDto: CreateAddressDto,
  ) {
    const address = await this.addressesService.create(userId, createDto);
    return {
      success: true,
      data: address,
    };
  }

  @Put(':id')
  async update(
    @Param('id') id: string,
    @CurrentUser('id') userId: string,
    @Body() updateDto: UpdateAddressDto,
  ) {
    const address = await this.addressesService.update(id, userId, updateDto);
    return {
      success: true,
      data: address,
    };
  }

  @Delete(':id')
  async remove(
    @Param('id') id: string,
    @CurrentUser('id') userId: string,
  ) {
    await this.addressesService.remove(id, userId);
    return {
      success: true,
    };
  }
}
