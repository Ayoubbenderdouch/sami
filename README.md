# Game Shop International - Static SPA

Ein vollständiger E-Commerce Shop für Gaming Cards und digitale Produkte, gebaut als statische Single Page Application mit Supabase Backend.

## Features

- Multi-Language Support (EN, DE, FR, ES, IT, AR)
- Multi-Currency Support mit Live-Wechselkursen
- Supabase Authentication & Database
- Shopping Cart mit LocalStorage
- Responsive Design mit Tailwind CSS
- Stripe Payment Integration (vorbereitet)
- Real-time Produktsuche und Filter
- Order Management System

## Technologie-Stack

- **Frontend**: HTML5, Tailwind CSS, Alpine.js
- **Backend**: Supabase (PostgreSQL, Auth, Storage)
- **Hosting**: GitHub Pages
- **Payments**: Stripe (optional)
- **APIs**: ExchangeRate-API für Währungsumrechnung

## Setup Anleitung

### 1. Supabase Datenbank einrichten

1. Gehe zu [https://supabase.com](https://supabase.com) und erstelle ein Projekt
2. Öffne den SQL Editor in deinem Supabase Dashboard
3. Kopiere den Inhalt von `supabase-schema.sql`
4. Führe das SQL-Skript aus
5. Das Skript erstellt:
   - Alle benötigten Tabellen (products, categories, orders, etc.)
   - Row Level Security (RLS) Policies
   - Sample Data (8 Beispielprodukte)
   - Currency Rates
   - Countries

### 2. Supabase Konfiguration

Die Credentials sind bereits in `config.js` eingetragen:

```javascript
const SUPABASE_URL = 'https://hganerlglgrtyvyuelpv.supabase.co';
const SUPABASE_ANON_KEY = 'eyJhbGci...'; // Bereits konfiguriert
```

**Wichtig**: Bei einem Production Deployment solltest du:
- Die Credentials in Umgebungsvariablen auslagern
- Row Level Security Policies überprüfen
- Email-Bestätigungen aktivieren in Supabase Auth Settings

### 3. Stripe Integration (Optional)

Wenn du Zahlungen akzeptieren möchtest:

1. Erstelle einen Account bei [https://stripe.com](https://stripe.com)
2. Hole deinen **Publishable Key** aus dem Dashboard
3. Füge ihn in `config.js` ein:

```javascript
const STRIPE_PUBLISHABLE_KEY = 'pk_test_...';
```

4. Implementiere einen Webhook-Handler für Payment-Bestätigungen

### 4. Lokales Testen

Öffne einfach `index.html` in deinem Browser oder verwende einen lokalen Server:

```bash
# Mit Python
python3 -m http.server 8000

# Mit Node.js
npx http-server -p 8000

# Dann öffne: http://localhost:8000
```

## GitHub Pages Deployment

### Schritt 1: Git Repository erstellen

```bash
cd game-shop-static

# Git initialisieren
git init

# Alle Dateien hinzufügen
git add .

# Ersten Commit
git commit -m "Initial commit - Game Shop International"
```

### Schritt 2: GitHub Repository erstellen

1. Gehe zu [https://github.com](https://github.com)
2. Klicke auf "New Repository"
3. Name: `game-shop-international` (oder dein gewünschter Name)
4. **Wichtig**: Setze Repository auf **Public** (GitHub Pages kostenlos nur für public repos)
5. Klicke "Create Repository"

### Schritt 3: Repository verbinden und pushen

```bash
# Remote hinzufügen (ersetze USERNAME mit deinem GitHub Username)
git remote add origin https://github.com/USERNAME/game-shop-international.git

# Main Branch umbenennen (falls nötig)
git branch -M main

# Push zu GitHub
git push -u origin main
```

### Schritt 4: GitHub Pages aktivieren

1. Gehe zu deinem Repository auf GitHub
2. Klicke auf **Settings**
3. Scrolle zu **Pages** im linken Menü
4. Unter **Source**:
   - Branch: `main` auswählen
   - Folder: `/ (root)` auswählen
5. Klicke **Save**

### Schritt 5: Warten und testen

- GitHub baut deine Seite (dauert 1-3 Minuten)
- Deine Seite ist verfügbar unter:
  ```
  https://USERNAME.github.io/game-shop-international/
  ```
- Status kannst du unter **Actions** Tab sehen

## Custom Domain (Optional)

Falls du eine eigene Domain nutzen möchtest:

1. Gehe zu Repository → Settings → Pages
2. Unter "Custom domain" trage deine Domain ein (z.B. `shop.example.com`)
3. Bei deinem Domain-Provider, erstelle einen CNAME Record:
   ```
   CNAME shop USERNAME.github.io
   ```
4. Warte auf DNS-Propagation (kann bis 24h dauern)
5. Aktiviere "Enforce HTTPS" in GitHub Pages Settings

## Projekt-Struktur

```
game-shop-static/
├── index.html              # Homepage
├── shop.html              # Produktliste mit Filtern
├── cart.html              # Warenkorb
├── checkout.html          # Checkout-Prozess
├── login.html             # Login-Seite
├── register.html          # Registrierung
├── config.js              # Konfiguration (Supabase, Stripe)
├── supabase-schema.sql    # Datenbank Schema
│
├── js/
│   ├── app.js             # Haupt-App Logik
│   ├── supabase-client.js # Supabase Helfer-Funktionen
│   └── translations.js    # Multi-Language Texte
│
├── css/                   # (Optional) Custom CSS
└── assets/                # (Optional) Bilder, Icons
```

## Datenbank-Tabellen

- **categories** - Produktkategorien
- **products** - Alle Produkte
- **profiles** - Benutzerprofile (erweitert auth.users)
- **orders** - Bestellungen
- **order_items** - Bestellpositionen
- **currency_rates** - Wechselkurse
- **countries** - Länder-Informationen

## Verwendung

### Produkte verwalten

Direkt in Supabase Dashboard:
1. Gehe zu **Table Editor**
2. Wähle **products** Tabelle
3. Füge neue Produkte hinzu oder bearbeite bestehende

Beispiel neues Produkt:
```sql
INSERT INTO products (category_id, name, slug, description, price, stock_quantity, image_url)
VALUES (
    (SELECT id FROM categories WHERE slug = 'gaming-cards' LIMIT 1),
    'Steam Wallet $50',
    'steam-wallet-50',
    'Steam Digital Wallet Code - $50 USD',
    50.00,
    100,
    'https://example.com/steam-50.jpg'
);
```

### Bestellungen anzeigen

```sql
SELECT
    o.order_number,
    o.customer_email,
    o.total,
    o.status,
    o.created_at
FROM orders o
ORDER BY o.created_at DESC;
```

### Wechselkurse aktualisieren

Die Wechselkurse werden automatisch von der ExchangeRate-API geladen und 1 Stunde gecached.

Manuell aktualisieren in Supabase:
```sql
UPDATE currency_rates
SET rate_to_usd = 0.92
WHERE currency_code = 'EUR';
```

## Sicherheit

### WICHTIG - Production Checklist:

- [ ] Supabase Email Confirmation aktivieren
- [ ] RLS Policies überprüfen
- [ ] API Keys in Umgebungsvariablen
- [ ] Stripe Webhooks einrichten
- [ ] HTTPS erzwingen
- [ ] CORS konfigurieren
- [ ] Rate Limiting implementieren
- [ ] Input Validation
- [ ] XSS Protection

### Row Level Security (RLS)

Bereits konfiguriert in `supabase-schema.sql`:
- Öffentlicher Lesezugriff auf Produkte und Kategorien
- Benutzer können nur eigene Bestellungen sehen
- Benutzer können nur eigenes Profil bearbeiten

## Troubleshooting

### Produkte werden nicht angezeigt

1. Öffne Browser Console (F12)
2. Prüfe auf JavaScript-Fehler
3. Prüfe Supabase Credentials in `config.js`
4. Prüfe ob `supabase-schema.sql` korrekt ausgeführt wurde

### Cart funktioniert nicht

1. Prüfe ob LocalStorage aktiviert ist (Private Mode deaktivieren)
2. Console öffnen und `localStorage.getItem('cart')` eingeben
3. Cache leeren und neu laden

### GitHub Pages zeigt 404

1. Warte 5-10 Minuten nach dem Push
2. Prüfe unter **Settings → Pages** ob die richtige Branch gewählt ist
3. Prüfe unter **Actions** ob der Build erfolgreich war

### Supabase Connection Error

1. Prüfe SUPABASE_URL und SUPABASE_ANON_KEY
2. Prüfe in Supabase Dashboard unter **Settings → API**
3. Stelle sicher dass RLS aktiviert ist

## Kosten

- **Supabase Free Tier**: 500MB Datenbank, 1GB Dateitransfer, 50k MAUs
- **GitHub Pages**: Kostenlos (100GB Bandbreite/Monat)
- **ExchangeRate-API**: Kostenlos (1500 Requests/Monat)
- **Stripe**: Keine monatlichen Kosten, nur 2.9% + 30¢ pro Transaktion

## Weiterentwicklung

### Features die du hinzufügen kannst:

1. **Admin Dashboard** - Produkte über UI verwalten
2. **Produktbewertungen** - Rating-System
3. **Wishlist** - Favoriten speichern
4. **Email-Benachrichtigungen** - Order Confirmations
5. **Coupons/Discounts** - Rabattcodes
6. **Affiliate System** - Partner-Programm
7. **Analytics** - Google Analytics Integration
8. **Search Autocomplete** - Verbesserte Suche
9. **Product Recommendations** - "Kunden kauften auch..."
10. **Live Chat** - Support-Chat

## Support

Bei Fragen oder Problemen:

1. Prüfe die Console auf Fehlermeldungen
2. Prüfe Supabase Logs
3. Prüfe GitHub Actions Logs
4. Erstelle ein Issue auf GitHub

## Lizenz

MIT License - Frei verwendbar für kommerzielle und private Projekte

---

**Viel Erfolg mit deinem Game Shop!**

Erstellt mit ❤️ und Claude AI
