import {
  WebSocketGateway,
  WebSocketServer,
  OnGatewayConnection,
  OnGatewayDisconnect,
  SubscribeMessage,
  MessageBody,
  ConnectedSocket,
} from '@nestjs/websockets';
import { Server, Socket } from 'socket.io';
import { JwtService } from '@nestjs/jwt';
import { PrismaService } from '../prisma/prisma.service';
import { Logger } from '@nestjs/common';

@WebSocketGateway({
  cors: { origin: '*' },
  namespace: '/realtime',
})
export class RealtimeGateway implements OnGatewayConnection, OnGatewayDisconnect {
  @WebSocketServer()
  server: Server;

  private readonly logger = new Logger(RealtimeGateway.name);

  constructor(
    private readonly jwtService: JwtService,
    private readonly prisma: PrismaService,
  ) {}

  async handleConnection(client: Socket) {
    this.logger.debug(`Client attempting to connect: ${client.id}`);
    
    // Extract token
    const token = client.handshake.auth?.token || client.handshake.headers?.authorization?.split(' ')[1];
    
    if (!token) {
      this.logger.warn(`Disconnecting client ${client.id}: No token provided`);
      client.disconnect();
      return;
    }

    try {
      const secret = process.env.JWT_SECRET || 'fallback-secret-for-dev';
      const payload = this.jwtService.verify(token, { secret });
      
      const user = await this.prisma.user.findUnique({ where: { id: payload.sub } });
      if (!user || user.status !== 'ACTIVE') {
        throw new Error('User inactive or not found');
      }

      // Attach user to client
      client.data.user = user;
      this.logger.debug(`Client ${client.id} authenticated as ${user.id} (${user.role})`);
    } catch (e) {
      this.logger.warn(`Disconnecting client ${client.id}: Invalid token`);
      client.disconnect();
    }
  }

  handleDisconnect(client: Socket) {
    this.logger.debug(`Client disconnected: ${client.id}`);
  }

  @SubscribeMessage('join_delivery')
  async handleJoinDelivery(
    @ConnectedSocket() client: Socket,
    @MessageBody() data: { deliveryId: string },
  ) {
    const user = client.data.user;
    if (!user) return { success: false, error: 'Unauthorized' };

    const { deliveryId } = data;
    if (!deliveryId) return { success: false, error: 'Missing deliveryId' };

    try {
      // Check authorization
      const delivery = await this.prisma.delivery.findUnique({
        where: { id: deliveryId },
      });

      if (!delivery) {
        return { success: false, error: 'Delivery not found' };
      }

      let authorized = false;
      if (user.role === 'CUSTOMER' && delivery.customerId === user.id) {
        authorized = true;
      } else if (user.role === 'RIDER') {
        // Authorized if they are the assigned rider
        if (delivery.riderId === user.id) {
          authorized = true;
        } else if (delivery.status === 'SEARCHING_RIDER') {
          // Alternatively, if they have an active offer for this delivery
          const offer = await this.prisma.deliveryOffer.findFirst({
            where: { deliveryId: delivery.id, riderId: user.id, status: 'PENDING' },
          });
          if (offer) {
            authorized = true;
          }
        }
      }

      if (!authorized) {
        this.logger.warn(`User ${user.id} unauthorized to join delivery ${deliveryId}`);
        return { success: false, error: 'Unauthorized for this delivery' };
      }

      const roomName = `delivery:${deliveryId}`;
      await client.join(roomName);
      this.logger.debug(`User ${user.id} joined room ${roomName}`);
      
      return { success: true };
    } catch (error) {
      this.logger.error(`Error joining delivery: ${error.message}`);
      return { success: false, error: 'Internal server error' };
    }
  }

  @SubscribeMessage('leave_delivery')
  async handleLeaveDelivery(
    @ConnectedSocket() client: Socket,
    @MessageBody() data: { deliveryId: string },
  ) {
    if (!data.deliveryId) return { success: false };
    const roomName = `delivery:${data.deliveryId}`;
    await client.leave(roomName);
    this.logger.debug(`Client ${client.id} left room ${roomName}`);
    return { success: true };
  }
}
