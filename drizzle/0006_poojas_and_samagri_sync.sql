ALTER TABLE "poojas" ADD COLUMN IF NOT EXISTS "category" varchar(150);--> statement-breakpoint
ALTER TABLE "poojas" ADD COLUMN IF NOT EXISTS "duration" varchar(100);--> statement-breakpoint
ALTER TABLE "poojas" ADD COLUMN IF NOT EXISTS "required_pandits" varchar(50);--> statement-breakpoint
ALTER TABLE "poojas" ADD COLUMN IF NOT EXISTS "samagri_price" numeric(10, 2) DEFAULT '0.00';--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "samagri_items" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"name" varchar(255) NOT NULL,
	"description" text,
	"price" numeric(10, 2) DEFAULT '0.00',
	"stock_quantity" integer DEFAULT 0,
	"unit" varchar(50) DEFAULT 'piece',
	"image_url" text,
	"is_active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

ALTER TABLE "samagri_items" ADD COLUMN IF NOT EXISTS "s_no" integer;--> statement-breakpoint
ALTER TABLE "samagri_items" ADD COLUMN IF NOT EXISTS "category" varchar(150);--> statement-breakpoint
ALTER TABLE "samagri_items" ADD COLUMN IF NOT EXISTS "name_english" varchar(255);--> statement-breakpoint
ALTER TABLE "samagri_items" ADD COLUMN IF NOT EXISTS "quantity" numeric(10, 2);--> statement-breakpoint
ALTER TABLE "samagri_items" ADD COLUMN IF NOT EXISTS "required_available" varchar(50) DEFAULT 'Required';--> statement-breakpoint
ALTER TABLE "samagri_items" ADD COLUMN IF NOT EXISTS "remarks" text;--> statement-breakpoint
ALTER TABLE "samagri_items" ALTER COLUMN "price" SET DEFAULT '0.00';--> statement-breakpoint
ALTER TABLE "samagri_items" ALTER COLUMN "price" DROP NOT NULL;
