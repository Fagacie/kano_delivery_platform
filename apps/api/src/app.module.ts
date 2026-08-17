import { Module } from '@nestjs/common';
import { AppController } from './app.controller';
import { AppService } from './app.service';
import { PrismaModule } from './prisma/prisma.module';
import { AuthModule } from './auth/auth.module';
import { UsersModule } from './users/users.module';
import { AddressesModule } from './addresses/addresses.module';
import { DeliveriesModule } from './deliveries/deliveries.module';

@Module({
  imports: [
    PrismaModule,
    AuthModule,
    UsersModule,
    AddressesModule,
    DeliveriesModule,
  ],
  controllers: [AppController],
  providers: [
    AppService,
  ],
})
export class AppModule {}
