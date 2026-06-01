-- =====================================================
-- indirimMi - TAM Migration (v2)
-- Supabase SQL Editor'e kopyalayıp çalıştırın
-- =====================================================

-- 1) listings tablosuna il/ilçe + stok ekle
ALTER TABLE listings
  ADD COLUMN IF NOT EXISTS province TEXT,
  ADD COLUMN IF NOT EXISTS district TEXT,
  ADD COLUMN IF NOT EXISTS stock_quantity INT DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS stock_remaining INT DEFAULT NULL;

-- 2) businesses tablosuna il/ilçe ekle
ALTER TABLE businesses
  ADD COLUMN IF NOT EXISTS province TEXT,
  ADD COLUMN IF NOT EXISTS district TEXT;

-- 3) profiles tablosuna müşteri konumu ekle
ALTER TABLE profiles
  ADD COLUMN IF NOT EXISTS province TEXT,
  ADD COLUMN IF NOT EXISTS district TEXT;

-- 4) QR okutma kayıtları tablosu (müşteri QR gösterince stok düşer)
CREATE TABLE IF NOT EXISTS qr_scans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  listing_id UUID NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  business_id UUID NOT NULL,
  user_id UUID REFERENCES profiles(id) ON DELETE SET NULL,
  scanned_at TIMESTAMPTZ DEFAULT NOW(),
  scan_code TEXT
);

-- 5) Yorum ve puanlama tablosu
CREATE TABLE IF NOT EXISTS reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id UUID NOT NULL,
  listing_id UUID REFERENCES listings(id) ON DELETE SET NULL,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  rating INT NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Her kullanıcı bir işletmeye tek yorum yapabilsin
CREATE UNIQUE INDEX IF NOT EXISTS reviews_user_business_unique
  ON reviews(user_id, business_id);

-- 6) Stok düşme fonksiyonu (atomic)
CREATE OR REPLACE FUNCTION decrement_stock(listing_uuid UUID)
RETURNS VOID AS $$
BEGIN
  UPDATE listings
  SET stock_remaining = GREATEST(0, stock_remaining - 1)
  WHERE id = listing_uuid
    AND stock_remaining > 0;
END;
$$ LANGUAGE plpgsql;

-- 7) RLS politikaları
ALTER TABLE qr_scans ENABLE ROW LEVEL SECURITY;
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;

-- QR Scans: herkes okuyup yazabilir
CREATE POLICY IF NOT EXISTS "qr_scans_insert" ON qr_scans FOR INSERT WITH CHECK (true);
CREATE POLICY IF NOT EXISTS "qr_scans_select" ON qr_scans FOR SELECT USING (true);

-- Reviews: herkes okuyabilir, kendi yorumunu yazabilir/silebilir
CREATE POLICY IF NOT EXISTS "reviews_select" ON reviews FOR SELECT USING (true);
CREATE POLICY IF NOT EXISTS "reviews_insert" ON reviews FOR INSERT WITH CHECK (true);
CREATE POLICY IF NOT EXISTS "reviews_delete" ON reviews FOR DELETE USING (auth.uid() = user_id);

-- =====================================================
-- BU SQL'İ ÇALIŞTIRDIKTAN SONRA UYGULAMA HAZIR!
-- =====================================================
