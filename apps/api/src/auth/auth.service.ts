import { Injectable, UnauthorizedException, BadRequestException } from '@nestjs/common';
import { UsersService } from '../users/users.service';
import { JwtService } from '@nestjs/jwt';
import { PrismaService } from '../prisma/prisma.service';
import * as bcrypt from 'bcrypt';
import { RegisterDto, LoginDto, RefreshTokenDto, ForgotPasswordDto, ResetPasswordDto } from './dto/auth.dto';
import * as crypto from 'crypto';

@Injectable()
export class AuthService {
  constructor(
    private usersService: UsersService,
    private jwtService: JwtService,
    private prisma: PrismaService,
  ) {}

  async register(registerDto: RegisterDto) {
    if (!['CUSTOMER', 'RIDER'].includes(registerDto.role)) {
      throw new BadRequestException('Invalid role for registration');
    }
    const salt = await bcrypt.genSalt(10);
    const passwordHash = await bcrypt.hash(registerDto.password, salt);

    const user = await this.usersService.create({
      phone: registerDto.phone,
      email: registerDto.email,
      passwordHash,
      firstName: registerDto.firstName,
      lastName: registerDto.lastName,
      role: registerDto.role,
    });

    return this.generateTokens(user.id, user.role);
  }

  async login(loginDto: LoginDto) {
    const user = await this.usersService.findByPhone(loginDto.phone);

    if (!user || user.status !== 'ACTIVE') {
      throw new UnauthorizedException('AUTH_INVALID_CREDENTIALS');
    }

    const isMatch = await bcrypt.compare(loginDto.password, user.passwordHash);
    if (!isMatch) {
      throw new UnauthorizedException('AUTH_INVALID_CREDENTIALS');
    }

    return this.generateTokens(user.id, user.role);
  }

  async refresh(refreshTokenDto: RefreshTokenDto) {
    // Hash the incoming refresh token to look it up
    const tokenHash = crypto.createHash('sha256').update(refreshTokenDto.refreshToken).digest('hex');

    const storedToken = await this.prisma.refreshToken.findFirst({
      where: { tokenHash, isRevoked: false },
      include: { user: true },
    });

    if (!storedToken || storedToken.expiresAt < new Date()) {
      throw new UnauthorizedException('Invalid or expired refresh token');
    }

    if (storedToken.user.status !== 'ACTIVE') {
      throw new UnauthorizedException('User account is not active');
    }

    // Revoke old token and generate new ones (Refresh Token Rotation)
    await this.prisma.refreshToken.update({
      where: { id: storedToken.id },
      data: { isRevoked: true },
    });

    return this.generateTokens(storedToken.user.id, storedToken.user.role);
  }

  async logout(userId: string, refreshTokenDto?: RefreshTokenDto) {
    if (refreshTokenDto?.refreshToken) {
      const tokenHash = crypto.createHash('sha256').update(refreshTokenDto.refreshToken).digest('hex');
      await this.prisma.refreshToken.updateMany({
        where: { userId, tokenHash },
        data: { isRevoked: true },
      });
    } else {
      // Logout from all devices if no specific token provided
      await this.prisma.refreshToken.updateMany({
        where: { userId, isRevoked: false },
        data: { isRevoked: true },
      });
    }
  }

  async forgotPassword(forgotPasswordDto: ForgotPasswordDto) {
    const user = await this.usersService.findByPhone(forgotPasswordDto.phone);
    if (!user || user.status !== 'ACTIVE') {
      // Return true to avoid credential enumeration
      return { success: true };
    }

    const resetToken = crypto.randomBytes(32).toString('hex');
    const resetTokenHash = crypto.createHash('sha256').update(resetToken).digest('hex');
    
    // Expires in 1 hour
    const expiresAt = new Date();
    expiresAt.setHours(expiresAt.getHours() + 1);

    await this.usersService.update(user.id, {
      passwordResetToken: resetTokenHash,
      passwordResetExpires: expiresAt,
    });

    // In a real application, send this token via SMS/Email
    // For now, we'll log it or assume it's sent.
    console.log(`[DEV ONLY] Reset token for ${user.phone}: ${resetToken}`);
    return { success: true };
  }

  async resetPassword(resetPasswordDto: ResetPasswordDto) {
    const tokenHash = crypto.createHash('sha256').update(resetPasswordDto.token).digest('hex');

    const user = await this.prisma.user.findFirst({
      where: {
        passwordResetToken: tokenHash,
        passwordResetExpires: { gt: new Date() },
      },
    });

    if (!user || user.status !== 'ACTIVE') {
      throw new BadRequestException('Invalid or expired reset token');
    }

    const salt = await bcrypt.genSalt(10);
    const passwordHash = await bcrypt.hash(resetPasswordDto.password, salt);

    await this.usersService.update(user.id, {
      passwordHash,
      passwordResetToken: null,
      passwordResetExpires: null,
    });

    // Revoke all existing refresh tokens
    await this.prisma.refreshToken.updateMany({
      where: { userId: user.id },
      data: { isRevoked: true },
    });

    return { success: true };
  }

  private async generateTokens(userId: string, role: string) {
    const payload = { sub: userId, role };
    
    const accessToken = this.jwtService.sign(payload);
    
    // Generate secure refresh token
    const refreshToken = crypto.randomBytes(64).toString('hex');
    const tokenHash = crypto.createHash('sha256').update(refreshToken).digest('hex');
    
    // Refresh token expires in 7 days
    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + 7);

    await this.prisma.refreshToken.create({
      data: {
        userId,
        tokenHash,
        expiresAt,
      },
    });

    return {
      accessToken,
      refreshToken,
    };
  }
}
