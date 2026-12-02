import { CanActivate, Injectable, NotFoundException } from "@nestjs/common";
import { ConfigService } from "@nestjs/config";

/** Hide a route when NODE_ENV is production */
@Injectable()
export class NonProductionGuard implements CanActivate {
    constructor(private readonly config: ConfigService) {}

    canActivate(): boolean {
        if (this.config.get<string>("NODE_ENV") == "production") {
            throw new NotFoundException();
        }
        return true;
    }
}
