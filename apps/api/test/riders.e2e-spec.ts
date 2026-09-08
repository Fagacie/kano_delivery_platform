import { Test, TestingModule } from '@nestjs/testing';
import { INestApplication, ValidationPipe } from '@nestjs/common';
import request from 'supertest';
import { AppModule } from './../src/app.module';
import { PrismaService } from './../src/prisma/prisma.service';

describe('RidersController (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  
  const testPhoneRider = '+2348000000001';
  const testPhoneCustomer = '+2348000000002';
  const testPassword = 'Password123';
  
  let riderAccessToken = '';
  let customerAccessToken = '';

  beforeAll(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(new ValidationPipe({ whitelist: true, transform: true }));
    await app.init();
    
    prisma = app.get<PrismaService>(PrismaService);
    
    // Clean up before tests
    await prisma.refreshToken.deleteMany();
    await prisma.user.deleteMany({ where: { phone: { in: [testPhoneRider, testPhoneCustomer] } } });

    // Register Rider
    const riderRes = await request(app.getHttpServer())
      .post('/api/v1/auth/register')
      .send({
        phone: testPhoneRider,
        password: testPassword,
        firstName: 'Test',
        lastName: 'Rider',
        role: 'RIDER'
      });
    riderAccessToken = riderRes.body.data.accessToken;

    // Register Customer
    const customerRes = await request(app.getHttpServer())
      .post('/api/v1/auth/register')
      .send({
        phone: testPhoneCustomer,
        password: testPassword,
        firstName: 'Test',
        lastName: 'Customer',
        role: 'CUSTOMER'
      });
    customerAccessToken = customerRes.body.data.accessToken;
  });

  afterAll(async () => {
    await prisma.refreshToken.deleteMany();
    await prisma.user.deleteMany({ where: { phone: { in: [testPhoneRider, testPhoneCustomer] } } });
    await app.close();
  });

  it('/api/v1/riders/me/availability (GET) - unauthenticated rejected', async () => {
    await request(app.getHttpServer())
      .get('/api/v1/riders/me/availability')
      .expect(401);
  });

  it('/api/v1/riders/me/availability (GET) - customer rejected (forbidden)', async () => {
    await request(app.getHttpServer())
      .get('/api/v1/riders/me/availability')
      .set('Authorization', `Bearer ${customerAccessToken}`)
      .expect(403);
  });

  it('/api/v1/riders/me/availability (GET) - success', async () => {
    const res = await request(app.getHttpServer())
      .get('/api/v1/riders/me/availability')
      .set('Authorization', `Bearer ${riderAccessToken}`)
      .expect(200);

    expect(res.body.success).toBe(true);
    expect(res.body.data.status).toBe('OFFLINE'); // Default status
  });

  it('/api/v1/riders/me/availability (PATCH) - success to ONLINE', async () => {
    const res = await request(app.getHttpServer())
      .patch('/api/v1/riders/me/availability')
      .set('Authorization', `Bearer ${riderAccessToken}`)
      .send({ status: 'ONLINE' })
      .expect(200);

    expect(res.body.success).toBe(true);
    expect(res.body.data.status).toBe('ONLINE');
    
    // Verify persistence
    const getRes = await request(app.getHttpServer())
      .get('/api/v1/riders/me/availability')
      .set('Authorization', `Bearer ${riderAccessToken}`)
      .expect(200);
      
    expect(getRes.body.data.status).toBe('ONLINE');
  });

  it('/api/v1/riders/me/availability (PATCH) - invalid status rejected', async () => {
    const res = await request(app.getHttpServer())
      .patch('/api/v1/riders/me/availability')
      .set('Authorization', `Bearer ${riderAccessToken}`)
      .send({ status: 'INVALID_STATUS' })
      .expect(400);

    expect(res.body.message).toContain('Status must be either ONLINE or OFFLINE');
  });

  it('/api/v1/riders/me/availability (PATCH) - customer rejected', async () => {
    await request(app.getHttpServer())
      .patch('/api/v1/riders/me/availability')
      .set('Authorization', `Bearer ${customerAccessToken}`)
      .send({ status: 'ONLINE' })
      .expect(403);
  });
});
