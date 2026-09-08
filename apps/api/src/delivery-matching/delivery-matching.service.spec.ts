import { Test, TestingModule } from '@nestjs/testing';
import { DeliveryMatchingService } from './delivery-matching.service';
import { PrismaService } from '../prisma/prisma.service';
import { NotificationsService } from '../notifications/notifications.service';

describe('DeliveryMatchingService', () => {
  let service: DeliveryMatchingService;
  let prisma: PrismaService;

  const mockPrisma = {
    delivery: {
      update: jest.fn(),
      findUnique: jest.fn(),
    },
    deliveryOffer: {
      findMany: jest.fn().mockResolvedValue([]),
      create: jest.fn(),
    },
    riderProfile: {
      findMany: jest.fn().mockResolvedValue([]),
    },
    $queryRaw: jest.fn(),
    $executeRaw: jest.fn(),
  };

  const mockNotifications = {
    create: jest.fn(),
    sendCustomerNotification: jest.fn(),
    sendRiderNotification: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        DeliveryMatchingService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: NotificationsService, useValue: mockNotifications },
      ],
    }).compile();

    service = module.get<DeliveryMatchingService>(DeliveryMatchingService);
    prisma = module.get<PrismaService>(PrismaService);
  });

  it('should be defined', () => {
    expect(service).toBeDefined();
  });

  describe('initiateRiderSearch', () => {
    it('should update delivery status to SEARCHING_RIDER and call matchNextRider', async () => {
      mockPrisma.delivery.update.mockResolvedValue({ id: 'd-1', status: 'SEARCHING_RIDER' });
      jest.spyOn(service, 'matchNextRider').mockResolvedValue(undefined);

      await service.initiateRiderSearch('d-1');

      expect(mockPrisma.delivery.update).toHaveBeenCalledWith({
        where: { id: 'd-1' },
        data: { status: 'SEARCHING_RIDER' },
      });
      expect(service.matchNextRider).toHaveBeenCalledWith('d-1');
    });
  });

  describe('matchNextRider', () => {
    afterEach(() => {
      jest.clearAllTimers();
    });

    it('should do nothing if delivery is not SEARCHING_RIDER', async () => {
      mockPrisma.delivery.findUnique.mockResolvedValue({ id: 'd-1', status: 'CONFIRMED' });
      
      await service.matchNextRider('d-1');

      expect(mockPrisma.riderProfile.findMany).not.toHaveBeenCalled();
    });

    it('should find an eligible rider and create an offer', async () => {
      jest.useFakeTimers();
      mockPrisma.delivery.findUnique.mockResolvedValue({ id: 'd-1', status: 'SEARCHING_RIDER' });
      mockPrisma.deliveryOffer.findMany.mockResolvedValue([]);
      mockPrisma.riderProfile.findMany.mockResolvedValue([{ id: 'r-1', userId: 'u-1' }]); // found rider
      mockPrisma.deliveryOffer.create.mockResolvedValue({ id: 'o-1' }); // created offer

      await service.matchNextRider('d-1');

      expect(mockPrisma.riderProfile.findMany).toHaveBeenCalledTimes(1);
      expect(mockPrisma.deliveryOffer.create).toHaveBeenCalledTimes(1);
      expect(mockNotifications.sendRiderNotification).not.toHaveBeenCalled(); // Wait, in matching service we call notificationsService.create, not sendRiderNotification
      
      jest.useRealTimers();
    });
  });
});
