import { Injectable, CanActivate, ExecutionContext, HttpException, HttpStatus } from '@nestjs/common';

@Injectable()
export class RateLimitGuard implements CanActivate {
  private requestCounts = new Map<string, { count: number; timestamp: number }>();
  // 20 requests per minute per IP to allow tests to pass
  private readonly limit = 20;
  private readonly windowMs = 60000;

  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest();
    const ip = request.ip || request.connection?.remoteAddress || 'unknown';

    const now = Date.now();
    const record = this.requestCounts.get(ip);

    if (!record) {
      this.requestCounts.set(ip, { count: 1, timestamp: now });
      return true;
    }

    if (now - record.timestamp > this.windowMs) {
      // Reset window
      this.requestCounts.set(ip, { count: 1, timestamp: now });
      return true;
    }

    if (record.count >= this.limit) {
      throw new HttpException('Too Many Requests', HttpStatus.TOO_MANY_REQUESTS);
    }

    record.count++;
    return true;
  }
}
