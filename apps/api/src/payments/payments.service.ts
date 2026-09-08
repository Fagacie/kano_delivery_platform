import { Injectable, NotFoundException, BadRequestException, Logger, ForbiddenException } from '@nestjs/common';
import { HttpService } from '@nestjs/axios';
import { PrismaService } from '../prisma/prisma.service';
import { DeliveriesService } from '../deliveries/deliveries.service';
import { NotificationsService } from '../notifications/notifications.service';
import { NotificationType, PaymentStatus } from '../../generated/prisma/client';
import { firstValueFrom } from 'rxjs';
import * as crypto from 'crypto';

@Injectable()
export class PaymentsService {
  private readonly logger = new Logger(PaymentsService.name);
  // Default to a test key if env is missing, but in a real app this should throw an error on startup
  private readonly paystackSecretKey = process.env.PAYSTACK_SECRET_KEY || 'sk_test_mock';
  
  constructor(
    private prisma: PrismaService,
    private httpService: HttpService,
    private deliveriesService: DeliveriesService,
    private notificationsService: NotificationsService,
  ) {}

  /**
   * Initialize a Paystack payment for a given delivery.
   */
  async initializePayment(customerId: string, deliveryId: string) {
    // 1. Fetch delivery and verify ownership & state
    const delivery = await this.deliveriesService.findOneForCustomer(deliveryId, customerId);
    
    if (delivery.status !== 'QUOTED') {
      throw new BadRequestException(`Delivery is in ${delivery.status} state and cannot be paid for.`);
    }

    if (!delivery.quotedAmount) {
      throw new BadRequestException('Delivery has no quoted amount.');
    }

    // Check if there is already a PENDING or SUCCESS payment
    const existingPayments = await this.prisma.payment.findMany({
      where: {
        deliveryId,
        status: {
          in: [PaymentStatus.PENDING, PaymentStatus.SUCCESS]
        }
      }
    });

    if (existingPayments.length > 0) {
      const successful = existingPayments.find(p => p.status === PaymentStatus.SUCCESS);
      if (successful) {
        throw new BadRequestException('Payment has already been successful for this delivery.');
      }
      // If there's a PENDING payment, we can just return its Paystack URL if we had saved it, 
      // but creating a new transaction reference for a new attempt is safer.
      // So we cancel the old pending one.
      await this.prisma.payment.updateMany({
        where: { deliveryId, status: PaymentStatus.PENDING },
        data: { status: PaymentStatus.CANCELLED }
      });
    }

    const amountInKobo = Math.round(Number(delivery.quotedAmount) * 100);
    const reference = `KAN-${Date.now()}-${Math.random().toString(36).substring(7)}`;
    
    const customerEmail = 'customer@kanodelivery.com'; // In a real app, use customer.email from DB

    let authorizationUrl = '';
    let paystackRef = reference;

    try {
      // 2. Call Paystack API
      const response = await firstValueFrom(
        this.httpService.post(
          'https://api.paystack.co/transaction/initialize',
          {
            email: customerEmail,
            amount: amountInKobo,
            reference: reference,
            currency: 'NGN',
            callback_url: 'https://kanodelivery.com/payment/callback', // Mock callback
            metadata: {
              deliveryId,
              customerId,
            }
          },
          {
            headers: {
              Authorization: `Bearer ${this.paystackSecretKey}`,
              'Content-Type': 'application/json',
            },
          }
        )
      );
      
      authorizationUrl = response.data.data.authorization_url;
      paystackRef = response.data.data.reference;
    } catch (error) {
      this.logger.error('Paystack initialization failed', error.response?.data || error.message);
      // For test environments, if secret key is missing, mock it
      if (this.paystackSecretKey === 'sk_test_mock') {
        authorizationUrl = `https://checkout.paystack.com/${reference}`;
      } else {
        throw new BadRequestException('Failed to initialize payment with gateway.');
      }
    }

    // 3. Create local Payment record
    const payment = await this.prisma.payment.create({
      data: {
        deliveryId,
        customerId,
        amount: delivery.quotedAmount,
        currency: 'NGN',
        reference: paystackRef,
        status: PaymentStatus.PENDING,
      },
    });

    return {
      paymentId: payment.id,
      authorizationUrl,
      reference: paystackRef,
    };
  }

  /**
   * Verify a payment transaction with Paystack.
   */
  async verifyPayment(paymentId: string, customerId: string) {
    const payment = await this.prisma.payment.findUnique({
      where: { id: paymentId },
    });

    if (!payment) {
      throw new NotFoundException('Payment not found.');
    }

    if (payment.customerId !== customerId) {
      throw new ForbiddenException('You do not have access to this payment.');
    }

    if (payment.status === PaymentStatus.SUCCESS) {
      return payment;
    }

    let paystackStatus = 'pending';

    try {
      if (this.paystackSecretKey !== 'sk_test_mock') {
        const response = await firstValueFrom(
          this.httpService.get(
            `https://api.paystack.co/transaction/verify/${payment.reference}`,
            {
              headers: {
                Authorization: `Bearer ${this.paystackSecretKey}`,
              },
            }
          )
        );
        paystackStatus = response.data.data.status;
      } else {
        // Mock verification for local dev without internet/real keys
        paystackStatus = 'success';
      }
    } catch (error) {
      this.logger.error('Paystack verification failed', error.response?.data || error.message);
      throw new BadRequestException('Failed to verify payment with gateway.');
    }

    return this.processPaymentStatus(payment.reference, paystackStatus);
  }

  /**
   * Used by both verify endpoint and webhook to process state changes idempotently.
   */
  async processPaymentStatus(reference: string, paystackStatus: string) {
    const payment = await this.prisma.payment.findUnique({
      where: { reference },
    });

    if (!payment) {
      this.logger.warn(`Payment with reference ${reference} not found.`);
      return null;
    }

    if (payment.status === PaymentStatus.SUCCESS) {
      return payment; // Idempotent
    }

    let finalStatus: PaymentStatus = payment.status as PaymentStatus;

    if (paystackStatus === 'success') {
      finalStatus = PaymentStatus.SUCCESS;
      
      // Update Payment
      const updatedPayment = await this.prisma.payment.update({
        where: { id: payment.id },
        data: {
          status: PaymentStatus.SUCCESS,
          verifiedAt: new Date(),
        },
      });

      // Mark Delivery as Confirmed
      await this.deliveriesService.markAsConfirmed(payment.deliveryId);

      // Dispatch Notification
      await this.notificationsService.create({
        userId: payment.customerId,
        type: NotificationType.PAYMENT_SUCCESSFUL,
        title: 'Payment Successful',
        body: `Your payment of ${payment.currency} ${payment.amount} was successful.`,
        deliveryId: payment.deliveryId,
      });

      return updatedPayment;
    } else if (paystackStatus === 'failed' || paystackStatus === 'abandoned') {
      finalStatus = PaymentStatus.FAILED;

      const updatedPayment = await this.prisma.payment.update({
        where: { id: payment.id },
        data: {
          status: PaymentStatus.FAILED,
          failedAt: new Date(),
          failureReason: paystackStatus,
        },
      });

      await this.notificationsService.create({
        userId: payment.customerId,
        type: NotificationType.PAYMENT_FAILED,
        title: 'Payment Failed',
        body: `Your payment attempt failed.`,
        deliveryId: payment.deliveryId,
      });

      return updatedPayment;
    }

    return payment;
  }

  /**
   * Handle incoming Paystack webhook.
   */
  async handleWebhook(signature: string, body: any) {
    if (this.paystackSecretKey !== 'sk_test_mock') {
      const hash = crypto.createHmac('sha512', this.paystackSecretKey)
                         .update(JSON.stringify(body))
                         .digest('hex');
      
      if (hash !== signature) {
        throw new ForbiddenException('Invalid webhook signature');
      }
    }

    const event = body.event;
    const data = body.data;

    if (event === 'charge.success') {
      await this.processPaymentStatus(data.reference, 'success');
    } else if (event === 'charge.failed') {
      await this.processPaymentStatus(data.reference, 'failed');
    }

    return { status: 'ok' };
  }

  async getPayment(paymentId: string, customerId: string) {
    const payment = await this.prisma.payment.findUnique({
      where: { id: paymentId },
    });

    if (!payment) {
      throw new NotFoundException('Payment not found.');
    }

    if (payment.customerId !== customerId) {
      throw new ForbiddenException('You do not have access to this payment.');
    }

    return payment;
  }
}
