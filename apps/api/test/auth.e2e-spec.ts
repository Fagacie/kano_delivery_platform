import { Test, TestingModule } from '@nestjs/testing';
import { INestApplication, ValidationPipe } from '@nestjs/common';
import request from 'supertest';
import { AppModule } from './../src/app.module';
import { PrismaService } from './../src/prisma/prisma.service';

describe('AuthController (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  
  const testPhone = '+2348000000000';
  const testPassword = 'Password123';
  let accessToken = '';
  let refreshToken = '';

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
    await prisma.user.deleteMany({ where: { phone: testPhone } });
  });

  afterAll(async () => {
    await prisma.refreshToken.deleteMany();
    await prisma.user.deleteMany({ where: { phone: testPhone } });
    await app.close();
  });

  it('/api/v1/auth/register (POST) - success', async () => {
    const response = await request(app.getHttpServer())
      .post('/api/v1/auth/register')
      .send({
        phone: testPhone,
        password: testPassword,
        firstName: 'Test',
        lastName: 'User',
        role: 'CUSTOMER'
      })
      .expect(201);
      
    expect(response.body.success).toBe(true);
    expect(response.body.data.accessToken).toBeDefined();
    expect(response.body.data.refreshToken).toBeDefined();
    
    accessToken = response.body.data.accessToken;
    refreshToken = response.body.data.refreshToken;
  });

  it('/api/v1/auth/register (POST) - duplicate phone', async () => {
    const response = await request(app.getHttpServer())
      .post('/api/v1/auth/register')
      .send({
        phone: testPhone,
        password: testPassword,
        firstName: 'Test2',
        lastName: 'User2',
        role: 'CUSTOMER'
      })
      .expect(409);
      
    expect(response.body.message).toContain('already exists');
  });

  it('/api/v1/auth/login (POST) - success', async () => {
    const response = await request(app.getHttpServer())
      .post('/api/v1/auth/login')
      .send({
        phone: testPhone,
        password: testPassword,
      })
      .expect(200);
      
    expect(response.body.success).toBe(true);
    expect(response.body.data.accessToken).toBeDefined();
    expect(response.body.data.refreshToken).toBeDefined();
    
    // Update tokens for subsequent tests
    accessToken = response.body.data.accessToken;
    refreshToken = response.body.data.refreshToken;
  });

  it('/api/v1/auth/login (POST) - invalid credentials', async () => {
    await request(app.getHttpServer())
      .post('/api/v1/auth/login')
      .send({
        phone: testPhone,
        password: 'wrongpassword',
      })
      .expect(401);
  });

  it('/api/v1/auth/refresh (POST) - success', async () => {
    const response = await request(app.getHttpServer())
      .post('/api/v1/auth/refresh')
      .send({
        refreshToken,
      })
      .expect(200);
      
    expect(response.body.success).toBe(true);
    expect(response.body.data.accessToken).toBeDefined();
    expect(response.body.data.refreshToken).toBeDefined();
    
    accessToken = response.body.data.accessToken;
    refreshToken = response.body.data.refreshToken;
  });

  it('/api/v1/auth/logout (POST) - success', async () => {
    await request(app.getHttpServer())
      .post('/api/v1/auth/logout')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        refreshToken,
      })
      .expect(200);
  });

  it('/api/v1/auth/refresh (POST) - fails after logout', async () => {
    await request(app.getHttpServer())
      .post('/api/v1/auth/refresh')
      .send({
        refreshToken,
      })
      .expect(401);
  });

  it('rate limits authentication endpoints after 20 requests', async () => {
    // The limit is 20 per IP per minute.
    let status = 200;
    for (let i = 0; i < 21; i++) {
      const res = await request(app.getHttpServer())
        .post('/api/v1/auth/login')
        .send({
          phone: testPhone,
          password: 'wrongpassword',
        });
      status = res.status;
    }
    
    expect(status).toBe(429);
  });
});
