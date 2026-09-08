import { IsEnum, IsNotEmpty } from 'class-validator';
import { RiderStatus } from '../../../generated/prisma/client';

export enum AllowedAvailabilityStatus {
  ONLINE = 'ONLINE',
  OFFLINE = 'OFFLINE',
}

export class UpdateAvailabilityDto {
  @IsEnum(AllowedAvailabilityStatus, {
    message: 'Status must be either ONLINE or OFFLINE',
  })
  @IsNotEmpty()
  status: RiderStatus;
}
