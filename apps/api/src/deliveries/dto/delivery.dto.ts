import { IsString, IsNotEmpty, IsOptional, IsNumber, IsBoolean, IsEnum, Min } from 'class-validator';
import { PackageSize, DeliveryPriority } from '../../../generated/prisma/client';

export class CreateDeliveryDto {
  @IsString()
  @IsNotEmpty()
  pickupAddressId: string;

  @IsString()
  @IsNotEmpty()
  destinationAddressId: string;

  @IsString()
  @IsNotEmpty()
  packageDescription: string;

  @IsString()
  @IsOptional()
  packageCategory?: string;

  @IsEnum(PackageSize)
  packageSize: PackageSize;

  @IsNumber()
  @Min(0)
  @IsOptional()
  packageWeightKg?: number;

  @IsNumber()
  @Min(0)
  @IsOptional()
  packageValue?: number;

  @IsBoolean()
  @IsOptional()
  fragile?: boolean;

  @IsEnum(DeliveryPriority)
  @IsOptional()
  priority?: DeliveryPriority;
}
