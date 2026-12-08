<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::unprepared(<<<'SQL'
CREATE OR REPLACE FUNCTION mudmar_validate_booking() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE b bookings%ROWTYPE; target_id bigint; slots integer; packages integer;
BEGIN
    IF TG_TABLE_NAME = 'bookings' THEN target_id := COALESCE(NEW.id, OLD.id);
    ELSE target_id := COALESCE(NEW.booking_id, OLD.booking_id); END IF;
    SELECT * INTO b FROM bookings WHERE id = target_id;
    IF NOT FOUND THEN RETURN NULL; END IF;
    SELECT count(*) INTO slots FROM slot_bookings WHERE booking_id = b.id;
    SELECT count(*) INTO packages FROM package_bookings WHERE booking_id = b.id;
    IF (b.type = 'slot' AND (slots <> 1 OR packages <> 0)) OR
       (b.type = 'package' AND (packages <> 1 OR slots <> 0)) THEN
        RAISE EXCEPTION 'Booking must have exactly one matching detail record' USING ERRCODE = '23514';
    END IF;
    IF EXISTS (SELECT 1 FROM slot_bookings s WHERE s.booking_id = b.id AND
        (s.blocks_availability <> (b.status IN ('pending','confirmed','completed')) OR
         (b.status = 'pending' AND s.hold_expires_at IS NULL))) THEN
        RAISE EXCEPTION 'Reservation state does not match booking state' USING ERRCODE = '23514';
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER booking_detail_required AFTER INSERT OR UPDATE ON bookings
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION mudmar_validate_booking();
CREATE CONSTRAINT TRIGGER slot_detail_required AFTER INSERT OR UPDATE OR DELETE ON slot_bookings
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION mudmar_validate_booking();
CREATE CONSTRAINT TRIGGER package_detail_required AFTER INSERT OR UPDATE OR DELETE ON package_bookings
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION mudmar_validate_booking();
CREATE OR REPLACE FUNCTION mudmar_sync_reservation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    UPDATE slot_bookings SET blocks_availability = NEW.status IN ('pending','confirmed','completed')
        WHERE booking_id = NEW.id;
    RETURN NEW;
END $$;
CREATE TRIGGER booking_reservation_state AFTER UPDATE OF status ON bookings
    FOR EACH ROW EXECUTE FUNCTION mudmar_sync_reservation();
CREATE OR REPLACE FUNCTION mudmar_validate_package_resource() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM packages p JOIN resources r ON r.place_id = p.place_id
                   WHERE p.id = NEW.package_id AND r.id = NEW.resource_id) THEN
        RAISE EXCEPTION 'Package resource must belong to the same place' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER package_resource_place BEFORE INSERT OR UPDATE ON package_resources
    FOR EACH ROW EXECUTE FUNCTION mudmar_validate_package_resource();
SQL);
    }

    public function down(): void
    {
        DB::unprepared('DROP FUNCTION IF EXISTS mudmar_validate_package_resource() CASCADE; DROP FUNCTION IF EXISTS mudmar_sync_reservation() CASCADE; DROP FUNCTION IF EXISTS mudmar_validate_booking() CASCADE;');
    }
};
