import { Logger } from "@nestjs/common";
import { ConfigService } from "@nestjs/config";
import { NestFactory } from "@nestjs/core";
import { RedisStore } from "connect-redis";
import session from "express-session";
import type { RedisClientType } from "redis";

import { AppModule } from "./app.module";
import { SESSION_COOKIE_NAME } from "./auth/session.constants";
import { REDIS_CLIENT } from "./redis/redis.constants";
import { NestExpressApplication } from "@nestjs/platform-express";

async function bootstrap(): Promise<void> {
    const app = await NestFactory.create<NestExpressApplication>(AppModule);
    const config = app.get(ConfigService);
    const logger = new Logger("Bootstrap");

    app.enableShutdownHooks();

    app.set("trust proxy", 1);
    // Session storage, backed by the connected Redis client from RedisModule.
    const redisClient = app.get<RedisClientType>(REDIS_CLIENT);
    const ttlSeconds = config.getOrThrow<number>("SESSION_TTL_SECONDS");

    app.use(
        session({
            store: new RedisStore({
                client: redisClient,
                prefix: "nestapi:session:",
                ttl: ttlSeconds,
            }),
            name: SESSION_COOKIE_NAME,
            secret: config.getOrThrow<string>("SECRET_KEY"),
            resave: false, // Prevents resaving unchanged sessions
            saveUninitialized: false, // Avoids creating blank sessions for guests
            cookie: {
                httpOnly: true, // Prevents XSS attacks from reading cookie data
                secure: config.get<boolean>("SESSION_COOKIE_SECURE") ?? false,
                maxAge: ttlSeconds * 1000, // Cookie lifetime matching the Redis TTL
            },
        }),
    );

    const port = config.getOrThrow<number>("PORT");
    await app.listen(port);
    logger.log(`Server running on port ${port}`);
}

void bootstrap();
