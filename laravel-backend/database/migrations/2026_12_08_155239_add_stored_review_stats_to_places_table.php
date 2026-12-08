<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        DB::statement('LOCK TABLE reviews IN SHARE ROW EXCLUSIVE MODE');
        Schema::table('places', function (Blueprint $table) {
            $table->bigInteger('rating_sum')->default(0);
            $table->bigInteger('total_reviews')->default(0);
        });
        DB::statement('ALTER TABLE places ADD COLUMN avg_rating double precision GENERATED ALWAYS AS (CASE WHEN total_reviews = 0 THEN NULL ELSE rating_sum::double precision / total_reviews END) STORED');
        DB::statement('ALTER TABLE places ADD CONSTRAINT places_review_stats_valid CHECK (total_reviews >= 0 AND rating_sum >= total_reviews AND rating_sum <= total_reviews * 5)');
        DB::statement(<<<'SQL'
            UPDATE places SET rating_sum = stats.rating_sum, total_reviews = stats.total_reviews
            FROM (SELECT place_id, sum(rating)::bigint AS rating_sum, count(*)::bigint AS total_reviews
                  FROM reviews WHERE status = 'published' GROUP BY place_id) stats
            WHERE places.id = stats.place_id
            SQL);
        DB::unprepared(<<<'SQL'
            CREATE OR REPLACE FUNCTION mudmar_sync_place_review_stats() RETURNS trigger LANGUAGE plpgsql AS $$
            DECLARE
                old_place bigint;
                new_place bigint;
                old_rating integer := 0;
                new_rating integer := 0;
                target_place bigint;
            BEGIN
                IF TG_OP = 'UPDATE' THEN
                    IF NEW.place_id = OLD.place_id AND NEW.status = OLD.status AND NEW.rating = OLD.rating THEN
                        RETURN NEW;
                    END IF;
                END IF;
                IF TG_OP <> 'INSERT' THEN
                    IF OLD.status = 'published' THEN
                        old_place := OLD.place_id;
                        old_rating := OLD.rating;
                    END IF;
                END IF;
                IF TG_OP <> 'DELETE' THEN
                    IF NEW.status = 'published' THEN
                        new_place := NEW.place_id;
                        new_rating := NEW.rating;
                    END IF;
                END IF;
                FOR target_place IN SELECT id FROM places WHERE id IN (old_place, new_place) ORDER BY id FOR UPDATE LOOP
                    UPDATE places SET
                        rating_sum = rating_sum + CASE WHEN id = new_place THEN new_rating ELSE 0 END
                                                - CASE WHEN id = old_place THEN old_rating ELSE 0 END,
                        total_reviews = total_reviews + CASE WHEN id = new_place THEN 1 ELSE 0 END
                                                      - CASE WHEN id = old_place THEN 1 ELSE 0 END
                    WHERE id = target_place;
                END LOOP;
                IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
                RETURN NEW;
            END;
            $$;
            CREATE TRIGGER reviews_sync_place_review_stats
            AFTER INSERT OR UPDATE OR DELETE ON reviews
            FOR EACH ROW EXECUTE FUNCTION mudmar_sync_place_review_stats();
            SQL);
    }

    public function down(): void
    {
        DB::unprepared('DROP TRIGGER IF EXISTS reviews_sync_place_review_stats ON reviews; DROP FUNCTION IF EXISTS mudmar_sync_place_review_stats();');
        DB::statement('ALTER TABLE places DROP CONSTRAINT IF EXISTS places_review_stats_valid');
        Schema::table('places', fn (Blueprint $table) => $table->dropColumn(['avg_rating', 'rating_sum', 'total_reviews']));
    }
};
