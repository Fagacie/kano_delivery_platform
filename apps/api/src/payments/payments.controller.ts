import { Controller, Post, Get, Param, Body, Headers, UseGuards, Req, HttpCode, HttpStatus } from '@nestjs/common';
import { PaymentsService } from './payments.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { UserRole } from '../../generated/prisma/client';

@Controller('api/v1/payments')
export class PaymentsController {
  constructor(private readonly paymentsService: PaymentsService) {}

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.CUSTOMER)
  @Post('initialize')
  async initializePayment(@Req() req, @Body('deliveryId') deliveryId: string) {
    return this.paymentsService.initializePayment(req.user.id, deliveryId);
  }

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.CUSTOMER)
  @Get(':id')
  async getPayment(@Req() req, @Param('id') id: string) {
    return this.paymentsService.getPayment(id, req.user.id);
  }

  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.CUSTOMER)
  @Post(':id/verify')
  async verifyPayment(@Req() req, @Param('id') id: string) {
    return this.paymentsService.verifyPayment(id, req.user.id);
  }

  // Webhook is unauthenticated but uses signature verification
  @Post('webhook')
  @HttpCode(HttpStatus.OK)
  async handleWebhook(
    @Headers('x-paystack-signature') signature: string,
    @Body() body: any,
  ) {
    return this.paymentsService.handleWebhook(signature, body);
  }
}
