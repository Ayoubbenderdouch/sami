-- Game Shop International - Supabase Database Schema
-- Execute this in your Supabase SQL Editor

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================
-- CATEGORIES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS categories (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) UNIQUE NOT NULL,
    description TEXT,
    image_url TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- PRODUCTS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS products (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    category_id UUID REFERENCES categories(id) ON DELETE SET NULL,
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) UNIQUE NOT NULL,
    description TEXT,
    short_description VARCHAR(500),
    image_url TEXT,
    price DECIMAL(10, 2) NOT NULL DEFAULT 0,
    original_price DECIMAL(10, 2),
    stock_quantity INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    is_digital BOOLEAN DEFAULT true,
    sku VARCHAR(100) UNIQUE,
    tags TEXT[],
    metadata JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- PROFILES TABLE (extends auth.users)
-- ============================================
CREATE TABLE IF NOT EXISTS profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email VARCHAR(255) UNIQUE NOT NULL,
    full_name VARCHAR(255),
    avatar_url TEXT,
    phone VARCHAR(50),
    country_code VARCHAR(2),
    currency VARCHAR(3) DEFAULT 'USD',
    language VARCHAR(5) DEFAULT 'en',
    timezone VARCHAR(50),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- ORDERS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    order_number VARCHAR(50) UNIQUE NOT NULL,
    status VARCHAR(50) DEFAULT 'pending',
    -- pending, processing, completed, cancelled, refunded

    -- Customer Info
    customer_email VARCHAR(255) NOT NULL,
    customer_name VARCHAR(255),
    customer_phone VARCHAR(50),

    -- Pricing
    subtotal DECIMAL(10, 2) NOT NULL DEFAULT 0,
    tax DECIMAL(10, 2) DEFAULT 0,
    discount DECIMAL(10, 2) DEFAULT 0,
    total DECIMAL(10, 2) NOT NULL DEFAULT 0,
    currency VARCHAR(3) DEFAULT 'USD',
    exchange_rate DECIMAL(10, 6) DEFAULT 1,

    -- Payment
    payment_method VARCHAR(50),
    payment_status VARCHAR(50) DEFAULT 'pending',
    payment_id VARCHAR(255),

    -- Additional Info
    notes TEXT,
    metadata JSONB,

    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- ORDER ITEMS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS order_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
    product_id UUID REFERENCES products(id) ON DELETE SET NULL,

    product_name VARCHAR(255) NOT NULL,
    product_sku VARCHAR(100),
    quantity INTEGER NOT NULL DEFAULT 1,
    unit_price DECIMAL(10, 2) NOT NULL,
    total_price DECIMAL(10, 2) NOT NULL,

    -- Digital delivery info
    digital_code TEXT,
    digital_code_delivered BOOLEAN DEFAULT false,
    digital_code_delivered_at TIMESTAMP WITH TIME ZONE,

    metadata JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- CURRENCY RATES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS currency_rates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    currency_code VARCHAR(3) UNIQUE NOT NULL,
    currency_name VARCHAR(100),
    symbol VARCHAR(10),
    rate_to_usd DECIMAL(10, 6) NOT NULL DEFAULT 1,
    is_active BOOLEAN DEFAULT true,
    last_updated TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- COUNTRIES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS countries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    country_code VARCHAR(2) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    default_currency VARCHAR(3) DEFAULT 'USD',
    default_language VARCHAR(5) DEFAULT 'en',
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- INDEXES
-- ============================================
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_active ON products(is_active);
CREATE INDEX idx_products_slug ON products(slug);
CREATE INDEX idx_orders_user ON orders(user_id);
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_orders_created ON orders(created_at DESC);
CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_order_items_product ON order_items(product_id);

-- ============================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================

-- Enable RLS
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE currency_rates ENABLE ROW LEVEL SECURITY;
ALTER TABLE countries ENABLE ROW LEVEL SECURITY;

-- Categories: Public read
CREATE POLICY "Categories are viewable by everyone" ON categories
    FOR SELECT USING (is_active = true);

-- Products: Public read
CREATE POLICY "Products are viewable by everyone" ON products
    FOR SELECT USING (is_active = true);

-- Profiles: Users can read/update their own profile
CREATE POLICY "Users can view own profile" ON profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON profiles
    FOR UPDATE USING (auth.uid() = id);

-- Orders: Users can view their own orders
CREATE POLICY "Users can view own orders" ON orders
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can create orders" ON orders
    FOR INSERT WITH CHECK (true);

-- Order Items: Users can view items from their orders
CREATE POLICY "Users can view own order items" ON order_items
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM orders
            WHERE orders.id = order_items.order_id
            AND orders.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can create order items" ON order_items
    FOR INSERT WITH CHECK (true);

-- Currency Rates: Public read
CREATE POLICY "Currency rates are viewable by everyone" ON currency_rates
    FOR SELECT USING (is_active = true);

-- Countries: Public read
CREATE POLICY "Countries are viewable by everyone" ON countries
    FOR SELECT USING (is_active = true);

-- ============================================
-- TRIGGERS FOR UPDATED_AT
-- ============================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_categories_updated_at BEFORE UPDATE ON categories
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_products_updated_at BEFORE UPDATE ON products
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_orders_updated_at BEFORE UPDATE ON orders
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- TRIGGER TO CREATE PROFILE ON USER SIGNUP
-- ============================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, full_name)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'full_name', '')
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================
-- SAMPLE DATA
-- ============================================

-- Insert sample categories
INSERT INTO categories (name, slug, description) VALUES
    ('Gaming Cards', 'gaming-cards', 'Gift cards for popular gaming platforms'),
    ('Subscriptions', 'subscriptions', 'Gaming subscriptions and memberships'),
    ('Digital Games', 'digital-games', 'Digital game codes and licenses'),
    ('In-Game Currency', 'in-game-currency', 'Virtual currency for popular games')
ON CONFLICT (slug) DO NOTHING;

-- Insert sample products
INSERT INTO products (category_id, name, slug, description, price, stock_quantity, image_url) VALUES
    ((SELECT id FROM categories WHERE slug = 'gaming-cards' LIMIT 1),
     'PlayStation Store $50', 'playstation-50',
     'PlayStation Store Gift Card - $50 USD', 50.00, 100,
     'https://via.placeholder.com/400x300/667eea/ffffff?text=PlayStation+$50'),

    ((SELECT id FROM categories WHERE slug = 'gaming-cards' LIMIT 1),
     'Xbox Gift Card $25', 'xbox-25',
     'Xbox Digital Gift Card - $25 USD', 25.00, 100,
     'https://via.placeholder.com/400x300/107c10/ffffff?text=Xbox+$25'),

    ((SELECT id FROM categories WHERE slug = 'gaming-cards' LIMIT 1),
     'Nintendo eShop $35', 'nintendo-35',
     'Nintendo eShop Digital Card - $35 USD', 35.00, 100,
     'https://via.placeholder.com/400x300/e60012/ffffff?text=Nintendo+$35'),

    ((SELECT id FROM categories WHERE slug = 'gaming-cards' LIMIT 1),
     'Steam Wallet $20', 'steam-20',
     'Steam Digital Wallet Code - $20 USD', 20.00, 100,
     'https://via.placeholder.com/400x300/171a21/ffffff?text=Steam+$20'),

    ((SELECT id FROM categories WHERE slug = 'subscriptions' LIMIT 1),
     'Xbox Game Pass Ultimate 3 Months', 'xbox-gamepass-3m',
     'Xbox Game Pass Ultimate - 3 Months Subscription', 44.99, 50,
     'https://via.placeholder.com/400x300/107c10/ffffff?text=Game+Pass'),

    ((SELECT id FROM categories WHERE slug = 'subscriptions' LIMIT 1),
     'PlayStation Plus 12 Months', 'ps-plus-12m',
     'PlayStation Plus - 12 Months Subscription', 59.99, 50,
     'https://via.placeholder.com/400x300/003087/ffffff?text=PS+Plus'),

    ((SELECT id FROM categories WHERE slug = 'in-game-currency' LIMIT 1),
     'Fortnite V-Bucks 2800', 'fortnite-vbucks-2800',
     'Fortnite V-Bucks - 2800 Points', 19.99, 200,
     'https://via.placeholder.com/400x300/5865f2/ffffff?text=V-Bucks'),

    ((SELECT id FROM categories WHERE slug = 'in-game-currency' LIMIT 1),
     'Roblox Gift Card $10', 'roblox-10',
     'Roblox Digital Gift Card - $10 USD', 10.00, 200,
     'https://via.placeholder.com/400x300/000000/ffffff?text=Roblox')
ON CONFLICT (slug) DO NOTHING;

-- Insert currency rates
INSERT INTO currency_rates (currency_code, currency_name, symbol, rate_to_usd) VALUES
    ('USD', 'US Dollar', '$', 1.00),
    ('EUR', 'Euro', '€', 0.92),
    ('GBP', 'British Pound', '£', 0.79),
    ('AED', 'UAE Dirham', 'AED', 3.67),
    ('SAR', 'Saudi Riyal', 'SAR', 3.75),
    ('EGP', 'Egyptian Pound', 'EGP', 30.90),
    ('JPY', 'Japanese Yen', '¥', 149.50),
    ('CAD', 'Canadian Dollar', 'C$', 1.36),
    ('AUD', 'Australian Dollar', 'A$', 1.53)
ON CONFLICT (currency_code) DO NOTHING;

-- Insert countries
INSERT INTO countries (country_code, name, default_currency, default_language) VALUES
    ('US', 'United States', 'USD', 'en'),
    ('GB', 'United Kingdom', 'GBP', 'en'),
    ('DE', 'Germany', 'EUR', 'de'),
    ('FR', 'France', 'EUR', 'fr'),
    ('ES', 'Spain', 'EUR', 'es'),
    ('IT', 'Italy', 'EUR', 'it'),
    ('AE', 'United Arab Emirates', 'AED', 'ar'),
    ('SA', 'Saudi Arabia', 'SAR', 'ar'),
    ('EG', 'Egypt', 'EGP', 'ar'),
    ('JP', 'Japan', 'JPY', 'en'),
    ('CA', 'Canada', 'CAD', 'en'),
    ('AU', 'Australia', 'AUD', 'en')
ON CONFLICT (country_code) DO NOTHING;

-- ============================================
-- COMPLETED
-- ============================================
-- Your database schema is ready!
-- You can now use the frontend application.
