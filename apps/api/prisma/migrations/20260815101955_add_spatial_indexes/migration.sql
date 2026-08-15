-- CreateSpatialIndex
CREATE INDEX "addresses_location_idx" ON "addresses" USING GIST ("location");
CREATE INDEX "delivery_locations_location_idx" ON "delivery_locations" USING GIST ("location");
CREATE INDEX "rider_location_updates_location_idx" ON "rider_location_updates" USING GIST ("location");
CREATE INDEX "delivery_zones_boundary_idx" ON "delivery_zones" USING GIST ("boundary");